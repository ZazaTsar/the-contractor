# The Contractor — Tradução Português (Brasil)

Tradução completa para **Português do Brasil (PT-BR)** dos scripts de jogador de **The Contractor by ZazaTsar** (`v2.0 beta 9.1`).

> Baseado em **The Contractor by ZazaTsar** (© 2026 ZazaTsar) — [repositório original](../../README.md).  
> Tradução PT-BR: **Markus Corazzione**.

## Como instalar (2 passos)

1. Instale primeiro a versão oficial a partir de **[Releases](../../releases)** (incluindo `plugins/` e os assets de `scripts/lib/`), conforme o [README principal](../../README.md#install-in-two-minutes).
2. Copie a pasta [`scripts/`](scripts) daqui para dentro da pasta onde está o `vodka.exe`, aceitando **mesclar pastas e substituir arquivos**.

> Nenhum arquivo do **VISE** (`xinput1_4.dll`, `vise_core.dll`, `vise.ini`, `plugins/vise-*.asi` ou bibliotecas compartilhadas em `scripts/lib/`) é alterado. Os plugins compilados (`.asi`/`.dll`) e os arquivos de dados/assets continuam sendo os da release oficial.

## O que está traduzido

- Aplicativo no celular (`Contratado` no ícone da tela inicial), cabeçalho, rodapé e navegação.
- **Modo História**, categorias, dossiês, contratos, relatórios, histórico, ranques e classificações.
- Menu **Mais** (*Controles*, *Dica Disfarce*, *Como Jogar* e *Sobre*).
- Prompts no mundo (`PEGAR DISFARCE`, `ELIMINAR`, `PEGAR MERCADORIA`), mensagens da Cigarra, dicas de disfarce, avisos de suspeita, papéis e painel admin (`F9`).
- Cenários de iate, balsa de festa, mansão, tiros longos, sequestros, eliminações e iscas.
- Arquivo de guia rápido em [`scripts/contractor.readme.txt`](scripts/contractor.readme.txt).

## Controles no jogo

- **Abrir o app:** pegue o celular (`Seta para Cima` / `D-pad Cima`) e toque no ícone **Contratado** ou pressione **RB / R1** (`Q` ou `Mouse 5`).
- **Pegar disfarce:** derrube alguém do mesmo sexo e aperte **Y** ou segure **B** (`LS + RS` no controle).
- **Voltar à roupa própria:** segure **B** / `LS + RS` sem nenhum corpo por perto.
- **Personalizar teclas:** dentro do app, em **Mais > Controles**.

## Nota técnica sobre acentos

- A tela do celular (`contractor_screen.luau` + `contractor_font.luau`) e a barra/chip de disfarce (`contractor_buff.luau` + `ui_kit_font.luau`) usam fontes que não incluem todos os glifos acentuados do português.
- O helper [`scripts/lib/contractor_ascii.luau`](scripts/lib/contractor_ascii.luau) converte caracteres UTF-8 acentuados para ASCII apenas nesses dois renderizadores, evitando `?` na tela e preservando alinhamento e largura de texto.
- Prompts nativos do jogo, notificações e o overlay ImGui continuam exibindo UTF-8 com acentuação PT-BR completa.
- Os protocolos IPC (`contractor_pay:`, `contractor_dress:`, `drug_dealer:`, `drug_menu: GFX `), nomes de eventos (`contractor_seen`, etc.) e chaves internas permanecem intactos.

## Como voltar para inglês

Copie novamente a pasta `scripts/` da release oficial por cima da sua pasta `scripts/` (e, se quiser, remova `scripts/lib/contractor_ascii.luau`).

## Créditos e licença

- **The Contractor by ZazaTsar** © 2026 ZazaTsar — licenciado sob **GNU GPL v3.0 only** ([LICENSE](../../LICENSE)) com os termos adicionais em [ADDITIONAL-TERMS.md](../../ADDITIONAL-TERMS.md).
- Tradução PT-BR por **Markus Corazzione**, distribuída sob a mesma licença.
- Todos os créditos originais (VISE, Luau, worldsmith/Zyder, KLVS e Z-ROX, Modmee, VODKA) permanecem os descritos no [README principal](../../README.md#credits--terms).
