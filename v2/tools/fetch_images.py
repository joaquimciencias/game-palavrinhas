#!/usr/bin/env python3
"""fetch_images.py

Aquisicao e integracao de fotografias reais no projeto Palavrinhas (Godot).
Le o banco do jogo (data/dataset.json), busca cada termo em um ou mais
provedores de imagem, valida a imagem, salva com nome padronizado, troca os
placeholders .svg por .jpg e reescreve os caminhos no banco e nas referencias
de codigo.

Provedores suportados (todos com opcao de uso sem chave):
    commons    Wikimedia Commons (CC / dominio publico) -- sem chave
    openverse  Openverse (WordPress, agregador CC)       -- sem chave
    pexels     Pexels (exige PEXELS_API_KEY)

Uso:
    python tools/fetch_images.py --dry-run
    python tools/fetch_images.py --provider commons --limit 3
    python tools/fetch_images.py --provider commons --assets-dir C:\\temp\\teste \\
        --no-update-dataset --no-update-code --contact-sheet C:\\temp\\sheet.png
    python tools/fetch_images.py --provider pexels --include-phrases --link-phrases

Opcoes principais:
    --provider {auto,commons,openverse,pexels}  (default: auto)
    --api-key/-k        Chave Pexels (ou variavel PEXELS_API_KEY / arquivo .env).
    --project-root      Raiz do projeto (padrao: diretorio acima de tools/).
    --dataset           Caminho do dataset.json.
    --assets-dir        Diretorio de imagens (padrao: assets/images/items).
    --limit N           Processa apenas os primeiros N itens (teste).
    --dry-run           Lista o plano sem baixar nada.
    --include-phrases   Inclui as 18 frases (default: so palavras com .svg).
    --link-phrases      Define image_file tambem para frases.
    --force             Rebaixa mesmo se o .jpg ja existir.
    --keep-svg          Nao apaga os .svg/.svg.import substituidos.
    --no-update-dataset Nao reescreve o dataset.json.
    --no-update-code    Nao reescreve referencias .gd/.tscn.
    --run-godot-import  Executa 'godot --headless --path <raiz> --import' ao final.
    --godot-path PATH   Caminho do executavel Godot.
    --min-width PX      Largura minima aceita (default 800).
    --max-size PX       Maior lado apos redimensionar (default 1600).
    --quality N         Qualidade JPEG (default 85).
    --delay S           Intervalo minimo entre requisicoes (default 0.5).
    --retries N         Tentativas por requisicao (default 3).
    --orientation OR  square|landscape|portrait (default square; so Pexels).
    --search-map FILE   JSON {word_code: termo_de_busca} para melhorar resultados.
    --min-score F       Pontuacao minima de relevancia do titulo (default 0.0).
    --contact-sheet P   Gera um PNG com os resultados para revisao visual.
    --credits FILE      JSON de atribuicao (default: logs/image_credits.json).

Codigos de saida: 0 = tudo certo, 2 = houve falhas, 1 = nada a fazer.
"""

from __future__ import annotations

import argparse
import html
import json
import logging
import os
import re
import shutil
import sys
import time
import unicodedata
from dataclasses import dataclass, field
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Tuple
from urllib.parse import quote, unquote

try:
    import requests
except ImportError:
    sys.exit("Dependencia ausente. Instale: pip install requests pillow")

try:
    from PIL import Image, ImageDraw
except ImportError:
    sys.exit("Dependencia ausente. Instale: pip install requests pillow")

LOG = logging.getLogger("assets")

PEXELS_ENDPOINT = "https://api.pexels.com/v1/search"
COMMONS_ENDPOINT = "https://commons.wikimedia.org/w/api.php"
OPENVERSE_ENDPOINT = "https://api.openverse.org/v1/images/"

MIN_BYTES = 10 * 1024
RELEVANCE_WARN = 0.25
DEFAULT_USER_AGENT = "PalavrinhasAssetFetcher/1.0 (projeto educacional local)"


@dataclass
class Config:
    api_key: str
    project_root: Path
    dataset_path: Path
    assets_dir: Path
    log_dir: Path
    provider: str = "auto"
    min_width: int = 800
    max_size: int = 1600
    jpeg_quality: int = 85
    delay: float = 0.5
    retries: int = 3
    timeout: int = 30
    per_page: int = 15
    orientation: str = "square"
    include_phrases: bool = False
    link_phrases: bool = False
    force: bool = False
    dry_run: bool = False
    keep_svg: bool = False
    update_dataset: bool = True
    update_code: bool = True
    limit: int = 0
    search_map: Dict[str, str] = field(default_factory=dict)
    godot_path: Optional[str] = None
    run_godot_import: bool = False
    min_score: float = 0.0
    max_retry_wait: float = 30.0
    contact_sheet: Optional[Path] = None
    credits_path: Optional[Path] = None
    wiki_titles: Dict[str, str] = field(default_factory=dict)
    queries: Dict[str, str] = field(default_factory=dict)
    prefer: Dict[str, str] = field(default_factory=dict)
    skip: List[str] = field(default_factory=list)


@dataclass
class Task:
    group: str
    word_code: str
    word_text: str
    phrase: bool
    old_image: str
    stem: str
    old_res: str
    new_res: str
    dest: Path
    link: bool
    query: str
    status: str = "pending"
    detail: str = ""
    photo_id: Optional[str] = None
    relevance: float = 0.0
    provider: str = ""
    meta: Dict[str, Any] = field(default_factory=dict)


def strip_accents(text: str) -> str:
    return "".join(c for c in unicodedata.normalize("NFD", text) if unicodedata.category(c) != "Mn")


def tokenize(text: str) -> List[str]:
    return [t for t in re.split(r"[^a-z0-9]+", strip_accents(text).lower()) if t]


def strip_html(text: str) -> str:
    return html.unescape(re.sub(r"<[^>]+>", "", text or "")).strip()


def relevance_score(query_tokens: Sequence[str], text: str) -> float:
    if not query_tokens:
        return 0.0
    hay = strip_accents(text or "").lower()
    hits = sum(1 for t in query_tokens if t in hay)
    return hits / float(len(query_tokens))


def load_env(paths: List[Path]) -> None:
    for p in paths:
        if p and p.exists():
            for line in p.read_text(encoding="utf-8").splitlines():
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                key, value = line.split("=", 1)
                os.environ.setdefault(key.strip(), value.strip())


def setup_logging(log_dir: Path) -> None:
    log_dir.mkdir(parents=True, exist_ok=True)
    fmt = logging.Formatter("%(asctime)s %(levelname)-7s %(message)s")
    LOG.setLevel(logging.INFO)
    LOG.handlers.clear()
    sh = logging.StreamHandler(sys.stdout)
    sh.setFormatter(fmt)
    fh = logging.FileHandler(log_dir / "fetch_images.log", encoding="utf-8")
    fh.setFormatter(fmt)
    LOG.addHandler(sh)
    LOG.addHandler(fh)


def parse_args(argv: Optional[List[str]] = None) -> argparse.Namespace:
    p = argparse.ArgumentParser(description="Aquisicao e integracao de fotos no Palavrinhas.")
    p.add_argument("-k", "--api-key", default=None)
    p.add_argument("--provider", default="auto", choices=["auto", "commons", "openverse", "pexels"])
    p.add_argument("--project-root", default=None)
    p.add_argument("--dataset", default=None)
    p.add_argument("--assets-dir", default=None)
    p.add_argument("--limit", type=int, default=0)
    p.add_argument("--dry-run", action="store_true")
    p.add_argument("--include-phrases", action="store_true")
    p.add_argument("--link-phrases", action="store_true")
    p.add_argument("--force", action="store_true")
    p.add_argument("--keep-svg", action="store_true")
    p.add_argument("--no-update-dataset", action="store_true")
    p.add_argument("--no-update-code", action="store_true")
    p.add_argument("--run-godot-import", action="store_true")
    p.add_argument("--godot-path", default=None)
    p.add_argument("--min-width", type=int, default=800)
    p.add_argument("--max-size", type=int, default=1600)
    p.add_argument("--quality", type=int, default=85)
    p.add_argument("--delay", type=float, default=0.5)
    p.add_argument("--retries", type=int, default=3)
    p.add_argument("--timeout", type=int, default=30)
    p.add_argument("--per-page", type=int, default=15)
    p.add_argument("--orientation", default="square", choices=["square", "landscape", "portrait"])
    p.add_argument("--search-map", default=None)
    p.add_argument("--overrides", default=None)
    p.add_argument("--min-score", type=float, default=0.0)
    p.add_argument("--max-retry-wait", type=float, default=30.0)
    p.add_argument("--contact-sheet", default=None)
    p.add_argument("--credits", default=None)
    return p.parse_args(argv)


def build_config(args: argparse.Namespace) -> Config:
    script_root = Path(__file__).resolve().parent
    project_root = Path(args.project_root).resolve() if args.project_root else script_root.parent
    load_env([project_root / ".env", script_root / ".env"])

    api_key = args.api_key or os.environ.get("PEXELS_API_KEY", "")
    if args.provider == "pexels" and not api_key:
        sys.exit("Chave Pexels ausente. Defina PEXELS_API_KEY ou use --api-key.")
    if not api_key:
        LOG.warning("Sem PEXELS_API_KEY: o provedor pexels sera ignorado.")

    dataset_path = Path(args.dataset) if args.dataset else project_root / "data" / "dataset.json"
    assets_dir = Path(args.assets_dir).resolve() if args.assets_dir else project_root / "assets" / "images" / "items"

    search_map: Dict[str, str] = {}
    if args.search_map:
        sm = Path(args.search_map)
        if not sm.exists():
            sys.exit(f"--search-map nao encontrado: {sm}")
        search_map = {str(k): str(v) for k, v in json.loads(sm.read_text(encoding="utf-8")).items()}

    overrides_path = Path(args.overrides) if args.overrides else script_root / "image_overrides.json"
    overrides: Dict[str, Any] = {}
    if overrides_path.exists():
        try:
            overrides = json.loads(overrides_path.read_text(encoding="utf-8"))
            LOG.info("Overrides de fontes: %s", overrides_path)
        except ValueError as exc:
            LOG.warning("Overrides invalidos em %s: %s", overrides_path, exc)
            overrides = {}

    queries = dict(overrides.get("queries", {}))
    queries.update(search_map)

    return Config(
        api_key=api_key,
        project_root=project_root,
        dataset_path=dataset_path,
        assets_dir=assets_dir,
        log_dir=project_root / "logs",
        provider=args.provider,
        min_width=args.min_width,
        max_size=args.max_size,
        jpeg_quality=args.quality,
        delay=args.delay,
        retries=args.retries,
        timeout=args.timeout,
        per_page=args.per_page,
        orientation=args.orientation,
        include_phrases=args.include_phrases,
        link_phrases=args.link_phrases,
        force=args.force,
        dry_run=args.dry_run,
        keep_svg=args.keep_svg,
        update_dataset=not args.no_update_dataset,
        update_code=not args.no_update_code,
        limit=args.limit,
        search_map=search_map,
        godot_path=args.godot_path or os.environ.get("GODOT_PATH"),
        run_godot_import=args.run_godot_import,
        min_score=args.min_score,
        max_retry_wait=args.max_retry_wait,
        contact_sheet=Path(args.contact_sheet).resolve() if args.contact_sheet else None,
        credits_path=Path(args.credits).resolve() if args.credits else project_root / "logs" / "image_credits.json",
        wiki_titles={str(k): str(v) for k, v in (overrides.get("wiki_titles") or {}).items()},
        queries=queries,
        prefer={str(k): str(v) for k, v in (overrides.get("prefer") or {}).items()},
        skip=[str(c) for c in (overrides.get("skip") or [])],
    )


def load_dataset(path: Path) -> Dict[str, Any]:
    if not path.exists():
        sys.exit(f"Dataset nao encontrado: {path}")
    return json.loads(path.read_text(encoding="utf-8"))


def save_dataset(path: Path, data: Dict[str, Any]) -> None:
    backup = path.with_suffix(path.suffix + ".bak")
    if path.exists():
        shutil.copy2(path, backup)
        LOG.info("Backup do dataset: %s", backup)
    tmp = path.with_suffix(path.suffix + ".tmp")
    tmp.write_text(json.dumps(data, ensure_ascii=False, indent="\t"), encoding="utf-8")
    os.replace(tmp, path)


def res_path(project_root: Path, path: Path) -> str:
    try:
        rel = path.resolve().relative_to(project_root.resolve())
    except ValueError:
        rel = path
    return "res://" + rel.as_posix()


def derive_stem(old_image: str, word_code: str) -> str:
    if old_image:
        base = os.path.basename(old_image.replace("\\", "/"))
        stem = os.path.splitext(base)[0]
        if stem:
            return stem
    return word_code[5:] if word_code.startswith("item_") else word_code


def build_tasks(cfg: Config, data: Dict[str, Any]) -> Tuple[List[Task], List[Tuple[str, str, str]]]:
    tasks: List[Task] = []
    skipped: List[Tuple[str, str, str]] = []
    for group in data.get("word_groups", []):
        gname = group.get("group_label", "")
        for w in group.get("words", []):
            code = str(w.get("word_code", ""))
            text = str(w.get("word_text", ""))
            phrase = bool(w.get("phrase_flag", False))
            old_image = str(w.get("image_file", "") or "")
            has_placeholder = bool(old_image)

            if phrase and not cfg.include_phrases:
                skipped.append((code, text, "frase (texto puro)"))
                continue
            if code in cfg.skip:
                skipped.append((code, text, "removido por override (sem foto adequada)"))
                continue
            if not has_placeholder and not cfg.include_phrases:
                skipped.append((code, text, "sem placeholder"))
                continue

            stem = derive_stem(old_image, code)
            dest = cfg.assets_dir / f"{stem}.jpg"
            new_res = res_path(cfg.project_root, dest)
            link = has_placeholder or (phrase and cfg.link_phrases)
            query = cfg.queries.get(code) or text
            tasks.append(Task(
                group=gname, word_code=code, word_text=text, phrase=phrase,
                old_image=old_image, stem=stem, old_res=old_image, new_res=new_res,
                dest=dest, link=link, query=query,
            ))
    if cfg.limit > 0:
        tasks = tasks[:cfg.limit]
    return tasks, skipped


class BaseClient:
    name = "base"
    min_delay = 0.0

    def __init__(self, cfg: Config) -> None:
        self.cfg = cfg
        self.session = requests.Session()
        self.session.headers.update({"User-Agent": DEFAULT_USER_AGENT})
        self._last_request = 0.0

    def _throttle(self) -> None:
        wait = max(self.cfg.delay, self.min_delay)
        elapsed = time.time() - self._last_request
        if elapsed < wait:
            time.sleep(wait - elapsed)
        self._last_request = time.time()

    def _get(self, url: str, **kwargs: Any) -> Optional[requests.Response]:
        backoff = 2.0
        for attempt in range(self.cfg.retries + 1):
            self._throttle()
            try:
                resp = self.session.get(url, timeout=self.cfg.timeout, **kwargs)
            except requests.RequestException as exc:
                LOG.warning("[%s] falha de rede: %s", self.name, exc)
                if attempt < self.cfg.retries:
                    time.sleep(backoff)
                    backoff *= 2
                    continue
                return None

            if resp.status_code == 429:
                retry_after = resp.headers.get("Retry-After", "")
                wait_s = float(retry_after) if retry_after.replace(".", "", 1).isdigit() else backoff
                LOG.warning("[%s] 429 (rate limit); aguardando %.1fs", self.name, wait_s)
                time.sleep(wait_s)
                backoff *= 2
                continue

            if 500 <= resp.status_code < 600:
                LOG.warning("[%s] HTTP %d; nova tentativa", self.name, resp.status_code)
                if attempt < self.cfg.retries:
                    time.sleep(backoff)
                    backoff *= 2
                    continue
                return None

            if resp.status_code != 200:
                LOG.error("[%s] HTTP %d: %s", self.name, resp.status_code, resp.text[:160])
                return None

            return resp

        return None

    def search(self, query: str) -> List[Dict[str, Any]]:
        raise NotImplementedError


class PexelsClient(BaseClient):
    name = "pexels"

    def search(self, query: str) -> List[Dict[str, Any]]:
        params: Dict[str, Any] = {"query": query, "per_page": self.cfg.per_page, "page": 1}
        if self.cfg.orientation:
            params["orientation"] = self.cfg.orientation
        resp = self._get(PEXELS_ENDPOINT, params=params, headers={"Authorization": self.cfg.api_key})
        if resp is None:
            return []
        try:
            return list(resp.json().get("photos", []))
        except ValueError:
            LOG.error("[pexels] JSON invalido em '%s'", query)
            return []


def commons_thumb_url(url: str, width: int) -> Optional[str]:
    base = (url or "").split("?")[0]
    match = re.search(r"/wikipedia/commons/thumb/[0-9a-f]/[0-9a-f]{2}/([^/]+)/", base)
    name = unquote(match.group(1)) if match else None
    if not name:
        match = re.search(r"/wikipedia/commons/(?:[0-9a-f]/){2}([^/]+)$", base)
        name = unquote(match.group(1)) if match else None
    if not name:
        return None
    return "https://commons.wikimedia.org/w/thumb.php?f=" + quote(name) + f"&w={width}"


class CommonsClient(BaseClient):
    name = "commons"
    min_delay = 1.0

    def search(self, query: str) -> List[Dict[str, Any]]:
        params = {
            "action": "query",
            "generator": "search",
            "gsrsearch": f"intitle:{query} filetype:bitmap",
            "gsrnamespace": 6,
            "gsrlimit": 20,
            "prop": "imageinfo",
            "iiprop": "url|size|mime|extmetadata",
            "iiurlwidth": self.cfg.max_size,
            "format": "json",
        }
        resp = self._get(COMMONS_ENDPOINT, params=params)
        if resp is None:
            return []
        try:
            payload = resp.json()
        except ValueError:
            LOG.error("[commons] JSON invalido em '%s'", query)
            return []

        photos: List[Dict[str, Any]] = []
        for page in (payload.get("query") or {}).get("pages", {}).values():
            info = (page.get("imageinfo") or [{}])[0]
            meta = info.get("extmetadata") or {}
            url = info.get("thumburl") or info.get("url")
            if not url:
                continue
            photos.append({
                "id": str(page.get("pageid")),
                "title": page.get("title", "").replace("File:", ""),
                "alt": page.get("title", ""),
                "width": info.get("width") or 0,
                "height": info.get("height") or 0,
                "mime": info.get("mime") or "",
                "src": {"large": commons_thumb_url(url, self.cfg.max_size) or url},
                "provider": self.name,
                "creator": strip_html((meta.get("Artist") or {}).get("value", "")),
                "license": strip_html((meta.get("LicenseShortName") or {}).get("value", "")),
                "license_url": strip_html((meta.get("LicenseUrl") or {}).get("value", "")),
                "landing": info.get("descriptionurl") or "",
            })
        return photos


class WikipediaClient(BaseClient):
    name = "wikipedia"
    min_delay = 2.5

    def __init__(self, cfg: Config) -> None:
        super().__init__(cfg)
        self.endpoint = "https://pt.wikipedia.org/w/api.php"

    def _photo(self, page: Dict[str, Any], title: str) -> Optional[Dict[str, Any]]:
        info = (page.get("imageinfo") or [{}])[0]
        thumb = page.get("thumbnail") or {}
        original = page.get("original") or {}
        url = thumb.get("source") or original.get("source") or info.get("url")
        if not url:
            return None
        width = int(thumb.get("width") or original.get("width") or info.get("width") or 0)
        height = int(thumb.get("height") or original.get("height") or info.get("height") or 0)
        return {
            "id": str(page.get("pageid") or page.get("title")),
            "title": title,
            "alt": title,
            "width": width or 99999,
            "height": height or 99999,
            "mime": info.get("mime") or "image/jpeg",
            "src": {"large": commons_thumb_url(url, self.cfg.max_size) or url},
            "provider": self.name,
            "creator": "",
            "license": "",
            "license_url": "",
            "landing": "https://pt.wikipedia.org/wiki/" + title.replace(" ", "_"),
        }

    def search(self, query: str) -> List[Dict[str, Any]]:
        params = {
            "action": "query",
            "prop": "pageimages",
            "piprop": "thumbnail|original",
            "pithumbsize": self.cfg.max_size,
            "titles": query,
            "redirects": 1,
            "format": "json",
        }
        resp = self._get(self.endpoint, params=params)
        if resp is None:
            return []
        try:
            payload = resp.json()
        except ValueError:
            LOG.error("[wikipedia] JSON invalido em '%s'", query)
            return []

        found: List[Dict[str, Any]] = []
        for page in (payload.get("query") or {}).get("pages", {}).values():
            if "missing" in page:
                continue
            photo = self._photo(page, str(page.get("title") or query))
            if photo is not None:
                found.append(photo)
        if found:
            return found

        params = {
            "action": "query",
            "generator": "search",
            "gsrsearch": query,
            "gsrnamespace": 0,
            "gsrlimit": 5,
            "prop": "pageimages",
            "piprop": "thumbnail|original",
            "pithumbsize": self.cfg.max_size,
            "format": "json",
        }
        resp = self._get(self.endpoint, params=params)
        if resp is None:
            return []
        try:
            payload = resp.json()
        except ValueError:
            return []

        for page in (payload.get("query") or {}).get("pages", {}).values():
            title = str(page.get("title") or "")
            photo = self._photo(page, title)
            if photo is not None:
                found.append(photo)
        return found


class OpenverseClient(BaseClient):
    name = "openverse"
    min_delay = 1.0

    def search(self, query: str) -> List[Dict[str, Any]]:
        params = {
            "q": query,
            "page_size": self.cfg.per_page,
            "category": "photograph",
            "extension": "jpg",
            "size": "large",
            "mature": "false",
        }
        resp = self._get(OPENVERSE_ENDPOINT, params=params)
        if resp is None:
            return []
        try:
            payload = resp.json()
        except ValueError:
            LOG.error("[openverse] JSON invalido em '%s'", query)
            return []

        photos: List[Dict[str, Any]] = []
        for item in payload.get("results", []):
            url = item.get("url") or item.get("thumbnail")
            if not url:
                continue
            photos.append({
                "id": str(item.get("id")),
                "title": item.get("title") or "",
                "alt": item.get("title") or "",
                "width": item.get("width") or 0,
                "height": item.get("height") or 0,
                "mime": "image/jpeg",
                "src": {"large": url},
                "provider": self.name,
                "creator": item.get("creator") or "",
                "license": (item.get("license") or "").upper(),
                "license_url": item.get("license_url") or "",
                "landing": item.get("foreign_landing_url") or "",
            })
        return photos


PROVIDERS = {
    "pexels": PexelsClient,
    "commons": CommonsClient,
    "wikipedia": WikipediaClient,
    "openverse": OpenverseClient,
}


def available_providers(cfg: Config) -> List[str]:
    chain = ["wikipedia", "commons"]
    if cfg.api_key:
        chain.append("pexels")
    chain.append("openverse")
    return chain


def choose_photo(
    photos: List[Dict[str, Any]], min_width: int, query_tokens: Sequence[str], min_score: float
) -> Optional[Dict[str, Any]]:
    best: Optional[Dict[str, Any]] = None
    best_key: Optional[Tuple[float, int]] = None
    for p in photos:
        width = int(p.get("width", 0) or 0)
        height = int(p.get("height", 0) or 0)
        if width < min_width or height <= 0:
            continue
        rel = relevance_score(query_tokens, (p.get("title") or "") + " " + (p.get("alt") or ""))
        if rel < min_score:
            continue
        key = (rel, min(width, 4000))
        if best_key is None or key > best_key:
            best_key = key
            best = p
    return best


def photo_url(photo: Dict[str, Any]) -> Optional[str]:
    src = photo.get("src", {}) or {}
    for name in ("large2x", "original", "large"):
        url = src.get(name)
        if url:
            return url
    return None


def download_and_validate(url: str, dest: Path, cfg: Config) -> Tuple[bool, str]:
    tmp = dest.with_suffix(dest.suffix + ".part")
    backoff = 2.0
    try:
        dest.parent.mkdir(parents=True, exist_ok=True)
        time.sleep(max(cfg.delay, 0.5))
        for attempt in range(cfg.retries + 1):
            try:
                resp = requests.get(url, timeout=cfg.timeout, stream=True, headers={"User-Agent": DEFAULT_USER_AGENT})
            except requests.RequestException as exc:
                if attempt >= cfg.retries:
                    return False, f"download falhou: {exc}"
                time.sleep(backoff)
                backoff *= 2
                continue

            if resp.status_code == 429:
                retry_after = resp.headers.get("Retry-After", "")
                wait = float(retry_after) if retry_after.replace(".", "", 1).isdigit() else backoff
                if wait > cfg.max_retry_wait:
                    return False, f"429 (Retry-After {wait:.0f}s acima do limite)"
                LOG.warning("  429 no download de %s; aguardando %.1fs", dest.name, wait)
                time.sleep(wait)
                backoff *= 2
                continue

            if 500 <= resp.status_code < 600:
                if attempt >= cfg.retries:
                    return False, f"HTTP {resp.status_code} no download"
                time.sleep(backoff)
                backoff *= 2
                continue

            resp.raise_for_status()
            with open(tmp, "wb") as fh:
                for chunk in resp.iter_content(chunk_size=8192):
                    if chunk:
                        fh.write(chunk)
            break
        else:
            return False, "download esgotou tentativas"

        size = tmp.stat().st_size
        if size < MIN_BYTES:
            tmp.unlink(missing_ok=True)
            return False, f"arquivo pequeno demais ({size} bytes)"

        with Image.open(tmp) as im:
            im.verify()
        with Image.open(tmp) as im:
            rgb = im.convert("RGB")
            width, height = rgb.size
            if width < cfg.min_width:
                tmp.unlink(missing_ok=True)
                return False, f"resolucao {width}x{height} abaixo do minimo {cfg.min_width}"
            if max(width, height) > cfg.max_size:
                ratio = cfg.max_size / float(max(width, height))
                rgb = rgb.resize((max(1, int(width * ratio)), max(1, int(height * ratio))), Image.LANCZOS)
            rgb.save(dest, "JPEG", quality=cfg.jpeg_quality, optimize=True)

        tmp.unlink(missing_ok=True)
        return True, f"{dest.stat().st_size} bytes"
    except requests.RequestException as exc:
        tmp.unlink(missing_ok=True)
        return False, f"download falhou: {exc}"
    except Exception as exc:
        tmp.unlink(missing_ok=True)
        return False, f"imagem invalida: {exc}"


def query_variants(query: str) -> List[str]:
    seen: List[str] = []
    for candidate in (query, strip_accents(query)):
        candidate = candidate.strip()
        if candidate and candidate not in seen:
            seen.append(candidate)
    return seen


def task_attempts(cfg: Config, task: Task) -> List[Tuple[str, str]]:
    mode = cfg.prefer.get(task.word_code, "auto")
    if mode == "skip":
        return []

    attempts: List[Tuple[str, str]] = []
    if mode in ("auto", "wikipedia", "wiki"):
        title = cfg.wiki_titles.get(task.word_code) or task.word_text
        attempts.append(("wikipedia", title))
    if mode in ("auto", "commons"):
        for q in query_variants(task.query):
            attempts.append(("commons", q))
    if mode == "auto":
        for q in query_variants(task.query):
            attempts.append(("openverse", q))
        if cfg.api_key:
            attempts.append(("pexels", task.query))

    forced = cfg.provider if cfg.provider != "auto" else ""
    if forced:
        filtered = [(p, q) for p, q in attempts if p == forced]
        attempts = filtered or [(forced, task.query)]
    return attempts


def fetch_candidates(
    clients: Dict[str, BaseClient], task: Task, cfg: Config
) -> List[Tuple[str, Dict[str, Any], float]]:
    tokens = tokenize(task.query)
    results: List[Tuple[str, Dict[str, Any], float]] = []
    seen = set()
    for name, query in task_attempts(cfg, task):
        client = clients.get(name)
        if client is None:
            continue
        photos = client.search(query)
        if not photos:
            continue
        choice = choose_photo(photos, cfg.min_width, tokens, cfg.min_score)
        if choice is None:
            continue
        key = str(choice.get("id") or photo_url(choice) or choice.get("title"))
        if key in seen:
            continue
        seen.add(key)
        rel = relevance_score(tokens, (choice.get("title") or "") + " " + (choice.get("alt") or ""))
        results.append((name, choice, rel))
    return results


def update_dataset(cfg: Config, data: Dict[str, Any], tasks: List[Task]) -> int:
    changed = 0
    for task in tasks:
        if not task.link or task.status not in ("ok", "exists"):
            continue
        for group in data.get("word_groups", []):
            for word in group.get("words", []):
                if word.get("word_code") == task.word_code:
                    if word.get("image_file") != task.new_res:
                        word["image_file"] = task.new_res
                        changed += 1
    return changed


def update_code_references(cfg: Config, tasks: List[Task]) -> int:
    mapping = {
        t.old_res: t.new_res
        for t in tasks
        if t.old_res and t.link and t.status in ("ok", "exists")
    }
    if not mapping:
        return 0
    changed_files = 0
    for path in cfg.project_root.rglob("*"):
        if path.suffix not in (".gd", ".tscn"):
            continue
        try:
            original = path.read_text(encoding="utf-8")
        except (OSError, UnicodeDecodeError):
            continue
        updated = original
        for old, new in mapping.items():
            if old in updated:
                updated = updated.replace(old, new)
        if updated != original:
            path.write_text(updated, encoding="utf-8")
            changed_files += 1
            LOG.info("Referencias atualizadas: %s", path.relative_to(cfg.project_root))
    return changed_files


def should_remove_svg(cfg: Config) -> bool:
    if cfg.keep_svg:
        return False
    if not (cfg.update_dataset or cfg.update_code):
        return False
    default_dir = (cfg.project_root / "assets" / "images" / "items").resolve()
    try:
        cfg.assets_dir.resolve().relative_to(default_dir)
    except ValueError:
        return False
    return True


def remove_old_svg(cfg: Config, task: Task) -> None:
    if not should_remove_svg(cfg) or not task.old_image:
        return
    rel = task.old_image.replace("res://", "")
    base = cfg.project_root / rel
    if not str(base.resolve()).startswith(str(cfg.project_root.resolve())):
        return
    candidates = {base.with_suffix(".svg"), base.with_suffix(".svg.import")}
    for target in candidates:
        try:
            if target.exists():
                target.unlink()
                LOG.info("Removido placeholder: %s", target.relative_to(cfg.project_root))
        except OSError as exc:
            LOG.warning("Nao foi possivel remover %s: %s", target, exc)


def maybe_run_godot_import(cfg: Config) -> None:
    if not cfg.run_godot_import:
        return
    if not cfg.godot_path:
        LOG.warning("--run-godot-import solicitado, mas GODOT_PATH/--godot-path ausente.")
        return
    import subprocess
    try:
        LOG.info("Executando Godot --import ...")
        subprocess.run(
            [cfg.godot_path, "--headless", "--path", str(cfg.project_root), "--import"],
            check=False,
        )
        LOG.info("Godot --import finalizado.")
    except Exception as exc:
        LOG.error("Falha ao executar godot --import: %s", exc)


def write_failure_report(cfg: Config, failures: List[Dict[str, Any]]) -> None:
    if not failures:
        return
    report = cfg.log_dir / "image_failures.json"
    report.write_text(json.dumps(failures, ensure_ascii=False, indent=2), encoding="utf-8")
    LOG.info("Relatorio de falhas: %s (%d itens)", report, len(failures))


def write_credits(cfg: Config, tasks: List[Task]) -> None:
    entries = []
    for t in tasks:
        if t.status not in ("ok", "exists"):
            continue
        entries.append({
            "word_code": t.word_code,
            "word_text": t.word_text,
            "file": t.dest.name,
            "provider": t.provider,
            "photo_id": t.photo_id,
            "title": t.meta.get("title", ""),
            "creator": t.meta.get("creator", ""),
            "license": t.meta.get("license", ""),
            "license_url": t.meta.get("license_url", ""),
            "source_url": t.meta.get("landing", ""),
        })
    if not entries:
        return
    cfg.credits_path.parent.mkdir(parents=True, exist_ok=True)
    existing = []
    if cfg.credits_path.exists():
        try:
            existing = json.loads(cfg.credits_path.read_text(encoding="utf-8"))
        except ValueError:
            existing = []
    by_file = {e["file"]: e for e in existing}
    for e in entries:
        by_file[e["file"]] = e
    cfg.credits_path.write_text(
        json.dumps(sorted(by_file.values(), key=lambda e: e["file"]), ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    LOG.info("Creditos de imagem: %s (%d arquivos)", cfg.credits_path, len(by_file))


def build_contact_sheet(tasks: List[Task], out: Path, thumb: int = 220, cols: int = 6) -> None:
    rows = [t for t in tasks if t.dest.exists()]
    if not rows:
        LOG.warning("--contact-sheet: nenhuma imagem baixada para montar a folha.")
        return
    pad = 8
    label_h = 44
    cell_w = thumb + pad * 2
    cell_h = thumb + label_h + pad * 2
    n_rows = (len(rows) + cols - 1) // cols
    sheet = Image.new("RGB", (cell_w * cols, cell_h * n_rows), (250, 250, 250))
    draw = ImageDraw.Draw(sheet)

    for index, task in enumerate(rows):
        col, row = index % cols, index // cols
        x0, y0 = col * cell_w + pad, row * cell_h + pad
        try:
            with Image.open(task.dest) as im:
                im = im.convert("RGB")
                im.thumbnail((thumb, thumb), Image.LANCZOS)
                sheet.paste(im, (x0, y0))
        except Exception:
            draw.rectangle([x0, y0, x0 + thumb, y0 + thumb], outline=(200, 0, 0), width=2)
        color = (20, 20, 20)
        draw.text((x0, y0 + thumb + 4), f"{task.word_text} ({task.stem})", fill=color)
        draw.text((x0, y0 + thumb + 20), f"{task.provider} score={task.relevance:.2f}", fill=(90, 90, 90))

    out.parent.mkdir(parents=True, exist_ok=True)
    sheet.save(out)
    LOG.info("Folha de revisao: %s (%d imagens)", out, len(rows))


def print_plan(tasks: List[Task], skipped: List[Tuple[str, str, str]], chain: Sequence[str]) -> None:
    LOG.info("Provedores: %s", " -> ".join(chain) if chain else "(nenhum)")
    LOG.info("=== PLANO DE AQUISICAO ===")
    for t in tasks:
        LOG.info("  [%s] '%s' -> %s (query='%s')", t.word_code, t.word_text, t.dest.name, t.query)
    LOG.info("Total a processar: %d", len(tasks))
    if skipped:
        LOG.info("Itens ignorados: %d", len(skipped))
        for code, text, reason in skipped:
            LOG.info("  - %s (%s): %s", code, text, reason)


def main(argv: Optional[List[str]] = None) -> int:
    args = parse_args(argv)
    cfg = build_config(args)
    setup_logging(cfg.log_dir)

    LOG.info("Projeto: %s", cfg.project_root)
    LOG.info("Dataset: %s", cfg.dataset_path)
    LOG.info("Assets : %s", cfg.assets_dir)

    data = load_dataset(cfg.dataset_path)
    tasks, skipped = build_tasks(cfg, data)

    if not tasks:
        LOG.error("Nenhum item para processar (verifique --include-phrases ou o dataset).")
        return 1

    chain = available_providers(cfg)
    if cfg.provider != "auto":
        chain = [cfg.provider]
    if cfg.provider == "pexels" and not cfg.api_key:
        chain = []
    print_plan(tasks, skipped, chain)
    if cfg.dry_run:
        LOG.info("--dry-run: nada foi baixado.")
        return 0
    if not chain:
        LOG.error("Nenhum provedor disponivel (sem chave Pexels e provedores keyless desativados).")
        return 1

    clients = {name: PROVIDERS[name](cfg) for name in chain}
    failures: List[Dict[str, Any]] = []

    for index, task in enumerate(tasks, start=1):
        LOG.info("[%d/%d] %s (%s)", index, len(tasks), task.word_text, task.word_code)

        if task.dest.exists() and not cfg.force:
            task.status = "exists"
            task.detail = "ja existe"
            task.meta = {}
            LOG.info("  ja existe: %s", task.dest.name)
            continue

        try:
            candidates = fetch_candidates(clients, task, cfg)
            if not candidates:
                task.status = "failed"
                task.detail = "nenhum resultado valido"
                LOG.error("  sem foto valida para '%s'", task.query)
                failures.append({"word_code": task.word_code, "query": task.query, "reason": task.detail})
                continue

            last_detail = "nenhuma tentativa foi baixada"
            for provider_name, photo, relevance in candidates:
                url = photo_url(photo)
                if not url:
                    last_detail = "foto sem URL de download"
                    continue
                ok, detail = download_and_validate(url, task.dest, cfg)
                if not ok:
                    last_detail = detail
                    LOG.warning("  tentativa [%s] falhou: %s", provider_name, detail)
                    continue

                task.status = "ok"
                task.detail = detail
                task.relevance = relevance
                task.photo_id = str(photo.get("id"))
                task.provider = photo.get("provider", provider_name)
                task.meta = {
                    "title": photo.get("title", ""),
                    "creator": photo.get("creator", ""),
                    "license": photo.get("license", ""),
                    "license_url": photo.get("license_url", ""),
                    "landing": photo.get("landing", ""),
                }
                if task.relevance < RELEVANCE_WARN:
                    LOG.warning("  relevancia baixa (%.2f) | titulo=%r", task.relevance, (photo.get("title") or "")[:80])
                LOG.info("  salvo: %s (%s) [%s]", task.dest.name, detail, task.provider)
                remove_old_svg(cfg, task)
                break
            else:
                task.status = "failed"
                task.detail = last_detail
                LOG.error("  falhou: %s", last_detail)
                failures.append({"word_code": task.word_code, "query": task.query, "reason": last_detail})

        except Exception as exc:
            task.status = "failed"
            task.detail = f"erro inesperado: {exc}"
            LOG.exception("  erro inesperado em %s", task.word_code)
            failures.append({"word_code": task.word_code, "query": task.query, "reason": task.detail})

    if cfg.update_dataset:
        changed = update_dataset(cfg, data, tasks)
        if changed:
            save_dataset(cfg.dataset_path, data)
            LOG.info("Dataset atualizado: %d caminho(s) de imagem.", changed)
        else:
            LOG.info("Dataset: nenhum caminho precisou ser alterado.")

    if cfg.update_code:
        changed_files = update_code_references(cfg, tasks)
        LOG.info("Referencias de codigo atualizadas em %d arquivo(s).", changed_files)

    maybe_run_godot_import(cfg)
    write_credits(cfg, tasks)
    write_failure_report(cfg, failures)
    if cfg.contact_sheet:
        build_contact_sheet(tasks, cfg.contact_sheet)

    ok_count = sum(1 for t in tasks if t.status in ("ok", "exists"))
    fail_count = sum(1 for t in tasks if t.status == "failed")
    LOG.info("=== RESUMO ===")
    LOG.info("Sucesso: %d | Falhas: %d | Ignorados: %d", ok_count, fail_count, len(skipped))
    LOG.info("Execute no Godot: o engine criara os arquivos .import ao reimportar os assets.")

    return 0 if fail_count == 0 else 2


if __name__ == "__main__":
    sys.exit(main())