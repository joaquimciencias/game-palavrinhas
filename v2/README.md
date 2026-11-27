# Jogo Educativo de Associação de Imagens e Palavras (Estilo BaBaDum)
## Desenvolvido com foco no Atendimento Educacional Especializado (AEE) para Estudantes com TEA (Autismo)

Este projeto foi totalmente estruturado e implementado na **Godot Engine 4 (4.7)** com base nas diretrizes pedagógicas da Escola Classe 302 Norte & UnDF, inspirado na jogabilidade de associação dinâmica do jogo **Ba ba dum**.

> **Vocabulário atual:** 29 itens no total (10 Animais, 12 Objetos, 5 Natureza e Lugares, 2 Alimentos), distribuídos em `data/dataset.json`.

---

### 🎨 1. Identidade Visual e Acessibilidade Sensorial (TEA)
- **Paleta em Tons Pastéis de Baixo Estímulo**: Cores suaves que evitam sobrecarga sensorial e fadiga visual.
  - Quadrante 1 (Superior Esquerdo): Amarelo Manteiga Pastel (`#FDF1B8`)
  - Quadrante 2 (Superior Direito): Verde Menta Pastel (`#C7E8D8`)
  - Quadrante 3 (Inferior Esquerdo): Pêssego / Rosa Bebê Pastel (`#FAD7CD`)
  - Quadrante 4 (Inferior Direito): Verde Sálvia / Oliva Pastel (`#D5D8B5`)
  - Indicador de Acerto: Verde Menta Suave (`#A9DFBF` / `#2ECC71`)
  - Fundo dos Menus: Azul Pastel Suave (`#EBF2F7`)
  - Palavra Central: Grafite Escuro / Navy (`#1B4F72`) com tipografia de alto contraste sem ofuscamento.
- **Áreas de Toque Amplas**: Botões e cartões com dimensões generosas (> 70px) e espaçamentos adequados para facilitar a coordenação motora.
- **Tipografia em Caixa Alta (Letras Bastão)**: Letras maiúsculas grandes e nítidas para apoiar a fase inicial de alfabetização e discriminação visual. Fonte `font_bold.ttf` em MSDF com cache de glifos.

---

### 🔊 2. Locuções e Vozes em Português (PT-BR) & Áudio Calibrado
- **Narrações em Português**:
  - Pronúncia de todas as palavras do vocabulário em ritmo pausado e claro.
  - Elogios carinhosos: *"Muito bem!"*, *"Parabéns!"*, *"Você acertou!"*.
  - Dica de incentivo sem punição: *"Tente outra vez!"*.
  - Instruções faladas da atividade acionáveis a qualquer momento pelo botão **OUVIR**.
  - Mensagem de celebração ao finalizar a rodada de 10 palavras.
- **Efeitos Sonoros (SFX) Acústicos Suaves**:
  - Passar o mouse (Hover): Som de "plop" sutil senoidal (330 Hz, macio).
  - Clique (Click): Som tátil de gota d'água / clique de madeira suave (volume moderado a -14dB).
  - Acerto: Melodia doce ascendente em marimba / harpa suave (0.4s).
  - Erro acolhedor: Toque macio neutro de madeira (sem buzinas, sem alarmes estridentes).
  - Vitória da Rodada: Arpeggio acústico suave e festivo.
  - Música de Fundo (BGM): Desativada por padrão (0%) para evitar sobrecarga auditiva, com melodia suave disponível se desejado.

---

### 🧸 3. Pedagogia do Erro Acolhedor (Sem Frustração)
- **Sem punição**: O estudante **não perde pontos, vidas ou estrelas**.
- Ao clicar no quadrante incorreto:
  - O quadrante realiza um tremor suave lateral (5px, 0.25s) e reduz a opacidade para 40% (indicando visualmente que aquela opção não corresponde ao alvo).
  - Toca o som suave e a locução: *"Tente outra vez!"*.
  - **Todos os outros quadrantes continuam ativos**, permitindo que a criança encontre a resposta correta de forma autônoma.
- Ao acertar:
  - O quadrante pulsa suavemente (106%), acende em verde menta e exibe uma marcação visual sutil de check.
  - Pausa de assimilação de 1.2s a 1.5s antes de carregar a próxima palavra para que o cérebro da criança processe o sucesso.

---

### 🕹️ 4. Níveis de Dificuldade, Proporção de Quadrantes e Mecânicas
- **Nível 1 (Iniciante / Fácil - 2 Opções de Escolha)**:
  - Exibe **apenas 2 opções** dispostas proporcionalmente lado a lado (50% de largura cada).
  - Distrator de categoria completamente diferente (Ex: `GATO` vs `BOLA`).
- **Nível 2 (Intermediário / Médio - 3 Opções de Escolha)**:
  - Exibe **3 opções** dispostas proporcionalmente (2 superiores de 50% cada + 1 inferior ocupando 100% da largura).
  - Distratores pertencentes ao mesmo campo semântico (Ex: `GATO` vs `CÃO` e `COELHO`).
- **Nível 3 (Avançado / Desafio - 4 Opções de Escolha)**:
  - Exibe **4 opções** organizadas no grid simétrico 2x2 clássico.
  - Distratores com sonoridade, fonologia ou grafia parecidas (Ex: `BOLA` vs `BOLO`, `BOTA` e `BONECA`).

---

### ✨ 5. Animações em Loop Suave (Idle) & Aura Verde Circular no Acerto
- **Animação em Loop Suave nos Itens (Idle)**:
  - Cada ilustração em exibição possui uma sutil respiração sinusoidal (escala entre `1.0` e `1.035` ao longo de ~2.4s).
  - Movimento orgânico com variação de fase por quadrante para evitar sensação robótica.
  - Pausada automaticamente caso a opção para desativar animações esteja ligada nas configurações.
- **Aura Verde Circular de Confirmação**:
  - Ao acertar a questão, uma **aura verde circular radiante** (`aura_green.svg`) surge e pulsa em volta do item correto.
  - Oferece um foco visual imediato e acolhedor para que a criança perceba com total clareza qual era a opção correta.

---

### ⚙️ 5. Menu de Configurações e Acessibilidade
- **Alternador de Animações (LIGADO / DESLIGADO)**:
  - Permite desligar completamente tremores, pulsos e transições de movimento para alunos com hipersensibilidade ao movimento visual.
- **Sliders de Volume Independentes**:
  - Volume da Voz / Pronúncia (Padrão: 80%).
  - Volume dos Efeitos Sonoros (Padrão: 50%).
  - Volume da Música BGM (Padrão: 0%).
- **Narrações Automáticas (Autoplay)**: Ativar/desativar voz automática ao abrir cada questão.
- **Personalização Visual**:
  - Caixa Alta / Caixa Baixa.
  - Tamanho da Fonte (Grande / Normal).
- **Persistência**: Todas as configurações são salvas automaticamente em `user://settings.cfg`.
- **Registro de Desempenho**: Histórico da sessão salvo localmente em `user://progresslog.json` para consulta de professores e mediadores.
- **Tipografia Acessível**: Fonte `font_bold.ttf` (MSDF) em caixa alta, alto contraste, sem serifas, otimizada para leitura em telas de baixo estímulo. Uma fonte OpenDyslexic está disponível em `assets/fonts/` para quem prefere, mas não é aplicada por padrão — para habilitar, substitua o recurso de fonte no editor de tema.

---

### 📂 6. Estrutura de Arquivos no Projeto
```text
res://
├── assets/
│   ├── audio/
│   │   ├── sfx/             # hover.wav, click.wav, correct.wav, wrong.wav, win.wav, bgm.wav
│   │   └── words/           # pronúncias em PT-BR de todos os itens, instruções e elogios
│   ├── fonts/               # font_bold.ttf, font_regular.ttf
│   └── images/
│       ├── items/           # 27 ilustrações em vetor SVG limpo
│       └── ui/              # Ícones de interface (speaker, back, check, trophy, star, etc.)
├── data/
│   └── dataset.json         # Banco de dados de palavras, categorias e distratores por nível
├── scenes/
│   ├── components/          # AccessibleButton.tscn, QuadrantCard.tscn
│   ├── gameplay/            # Gameplay.tscn
│   ├── main_menu/           # MainMenu.tscn, LevelSelectModal.tscn
│   ├── reward/              # RewardModal.tscn
│   └── settings/            # SettingsModal.tscn
├── scripts/
│   ├── autoload/            # DataManager.gd, AudioManager.gd, SettingsManager.gd
│   └── gameplay/            # GameplayController.gd
└── project.godot
```

---

### 🚀 7. Como Executar na Godot Engine
1. Abra a **Godot Engine 4.7**.
2. Na lista de projetos, selecione **"Palavrinhas"** (ou importe o `project.godot` desta pasta).
3. Clique em **Editar** ou pressione **F5** para jogar!

> **Nota de execução:** o projeto é exportável para **Web (HTML5)** e **Windows Desktop** (ver `export_presets.cfg`).
