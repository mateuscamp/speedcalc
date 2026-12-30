# 0001 — Calculadora em um binário com pacotes Blood separados por contexto

**Status:** Proposto
**Data:** 2026-12-30
**Driver ★:** cobertura de recursos da linguagem Blood (ADR-0003); a correção
decimal em 50 dígitos é a amostra

## Contexto

`speedcalc` é uma calculadora científica desktop baseada no SpeedCrunch, escrita
em Blood 0.0.26 (pré-alpha, sem compatibilidade entre versões antes de 1.0),
usada como experimento para testar a linguagem Blood (ADR-0003). O projeto é
pessoal, de um usuário, para desktop Linux (NixOS, Wayland), sem servidor, sem
rede e sem conta. A pasta do projeto nasce com um único arquivo `unit.blood`
vazio; ainda não há código.

Quantum atual: **um** — um binário nativo com um único dono do dado local
(arquivos de sessão e preferências no diretório XDG do usuário). Não há serviço
nem processo auxiliar. O que está em jogo é como separar as partes dentro
desse quantum.

## Alternativas consideradas

| Opção | Ganha | Perde | Por que não |
|---|---|---|---|
| Um pacote Blood único | zero cerimônia de manifesto | núcleo numérico e parser acoplados à UI; não dá para testar sem a janela; fronteira some em três sessões | fere legibilidade por agente e testabilidade |
| Workspace de pacotes com fronteira por contexto (**escolhida**) | núcleo puro testável headless; agente sabe onde mexer pelo caminho; sem FFI no workspace | mais manifests e uma checagem de dependências para manter | — |
| Processo separado para o núcleo (sidecar/IPC) | isolamento de falha | complexidade operacional e de empacotamento sem nenhum driver de modularidade com evidência | proibido pela regra "não distribuir sem evidência" |

## Decisão

Um workspace Blood com os pacotes abaixo, cada um num namespace igual ao nome
do pacote, e arestas de dependência só nestas direções:

```
calc.number   → (nenhum)
calc.expr     → (nenhum)
calc.eval     → calc.expr, calc.number
calc.session  → calc.eval
calc.ui       → calc.eval, calc.session, tui, terminal, ui.tokens, ui, ui.app
                (entry: calc.ui.main; v1 usa tui/terminal/ui.tokens, BF-1)
```

| Pacote | Contexto / subdomínio | Padrão | Suíte |
|---|---|---|---|
| `pkg/number` (`calc.number`) | núcleo: aritmética decimal, transcendentais, formatação numérica (ADR-0002) | domínio puro, sem I/O | pirâmide + vetores contra oráculo |
| `pkg/expr` (`calc.expr`) | núcleo: léxico, parser, AST | domínio puro, sem I/O | pirâmide |
| `pkg/eval` (`calc.eval`) | núcleo: avaliação, ambiente, builtins, constantes, formatação | domínio puro, sem I/O | pirâmide |
| `pkg/session` (`calc.session`) | suporte: sessão, histórico, persistência JSON, XDG | transaction script com borda de Fs | fluxo com `MemFs`/`TempDir` |
| `pkg/ui` (`calc.ui`) | interface: TUI no terminal (`pkg/tui`), entrada, histórico | camadas mínimas | FT headless (`tui.TestApp`) + fumaça manual |

Regras que decorrem da decisão:

- Nenhum pacote `calc.*` escreve C/`extern service`. `calc.ui` pode declarar
  `ffi: Ffi {}` e `allow_ffi` só nas deps oficiais da cadeia
  `tui`/`terminal`/`ui`/`ui.app`; a v1 usa a TUI (`tui`/`terminal`/`ui.tokens`,
  zero `c_sources` no Linux) porque a janela nativa `pkg/ui` está bloqueada
  por BF-1 (`docs/blood-findings.md`).
  `calc.ui` nunca fala com `calc.number` direto; recebe valores e erros já
  traduzidos por `calc.eval`.
- `calc.number`, `calc.expr` e `calc.eval` declaram `caps: []` (sem Fs, Env,
  Net, Process, Clock). `calc.session` fica com o mínimo para resolver o XDG e
  gravar (`Fs`, `Env`). Nenhum pacote declara `Net` ou `Process`.
- Unidades, constantes e funções começam como dados dentro de `calc.eval`.
  Um pacote novo só nasce quando uma fronteira tiver razão própria, com ADR.
- A frente de cada pacote é o que é `pub`; o resto é `priv`. Como Blood não tem
  import, o acesso entre pacotes é pelo caminho completo e só existe se a
  dependência estiver no `package.blood`.

## Consequências

**Ganha:** o núcleo de cálculo (o ★ depende dele) roda em `blood test` sem
janela e sem disco; um erro de motor fica contido em `calc.number`; a UI pode
ser substituída (desktop, depois tui) sem tocar no domínio.

**Perde:** cada capacidade nova pode pedir pacote e manifesto; chamadas entre
pacotes ficam qualificadas pelo nome do pacote; há um script de checagem de
fronteira e de `caps` para escrever e manter.

**Aceito conscientemente:** a UI desktop depende de `pkg/ui`, que é Blood
pré-alpha e usa C por baixo (`allow_ffi` nos `Dep` de `ui`); quebra de API do
`pkg/ui` numa atualização de toolchain é esperada e vira tarefa de upgrade, não
motivo para puxar cálculo para dentro da UI. Gatilho para rever: se a UI
precisar de outra linguagem/host, a fronteira `calc.ui → calc.eval` é o corte.

## Governança

| O que verifica | Mecanismo | Onde roda | Falha quando |
|---|---|---|---|
| Grafo de dependências permitido | script de `make check` lê os `package.blood` e compara as arestas com a tabela acima | `make check` e CI | qualquer aresta fora da tabela ou ciclo entre pacotes; a falha cita ADR-0001 |
| Sem C/FFI escrito no workspace | script de `make check` procura `extern service`/`allow_ffi` no código `.blood` de `calc.*` e permite `allow_ffi`/`ffi` em `calc.ui` só nas deps oficiais `tui`/`terminal`/`ui`/`ui.app` | `make check` e CI | qualquer C escrito em pacote `calc.*` ou `allow_ffi` fora da cadeia oficial; falha cita ADR-0001 |
| Caps mínimas | script de `make check` confere `caps` de cada pacote | `make check` e CI | `Net`/`Process` em qualquer pacote; cap além do previsto em `calc.*` |
| Legibilidade por agente | teste de tamanho de arquivo (<500 linhas), função (teto 40, alvo 4–20) e nomes proibidos | `make check` e CI | limite excedido; a falha cita o ADR |

Regra derivada no `AGENTS.md`: fronteira e caps do bloco "Contextos e
fronteiras".

## Notas

Autor: agente (OpenCode) · Criado em: 2026-12-30 · Aprovado em: —
Substitui: —
