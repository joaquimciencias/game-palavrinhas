#!/usr/bin/env python3
"""fetch_pexels_images.py (compatibilidade)

Wrapper mantido para nao quebrar chamadas antigas. O fetcher generalizado
suporta Commons e Openverse sem chave, alem do Pexels:

    python tools/fetch_images.py --provider commons
    python tools/fetch_images.py --provider openverse
    python tools/fetch_images.py --provider pexels

Sem --provider explicito, este wrapper assume pexels.
"""

from __future__ import annotations

import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from fetch_images import main  # noqa: E402


if __name__ == "__main__":
    argv = sys.argv[1:]
    if not any(a == "--provider" or a.startswith("--provider=") or a in ("-h", "--help") for a in argv):
        argv = ["--provider", "pexels"] + argv
    sys.exit(main(argv))