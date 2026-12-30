# speedcalc

Calculadora científica desktop (decimal, 50 dígitos) baseada no SpeedCrunch,
escrita em Blood 0.0.26. **Objetivo: testar a linguagem Blood** usando a
calculadora como carga real — não é paridade de produto com o SpeedCrunch
(ADR-0003). Licença: GPL-3.0-or-later.
Arquitetura: monólito modular em pacotes Blood · Quantum: 1 binário nativo,
dono dos arquivos de sessão/config do usuário. ADRs em `docs/adr/`.

## Gate de entrega (obrigatório; pedido de commit/PR não pula)

Antes de qualquer `git commit`, `git push` ou PR:

1. `docs/gates/<branch-com-barras-como-hifen>.md` copiado de
   `docs/gates/TEMPLATE.md`, **no índice** (`git add`), com as 7 seções
   preenchidas e sem marcador de template (`PREENCHER`/`TODO`/`TBD`/`{{...}}`).
2. `make gate` verde: confere evidência + `tools/check_secrets.sh` +
   `make check` + `tools/check_selftest.sh` (falsificação das fitness
   functions). Hooks `pre-commit` e `pre-push` em `.githooks/` rodam o mesmo
   gate; ative com `make hooks` (o `.envrc` também configura).
3. `revisao-de-codigo` e `revisao-engenharia` em contexto separado no diff da
   fatia; achados `RC-*`/`RE-*` abertos entram na evidência e no PR.
4. `code-audit` do diff com alegações e verificações (vermelho de regressão em
   cópia descartável). Não rodou? O PR fica **draft** e a evidência diz isso.

Se o usuário pedir commit/PR e o gate não passou: **pare antes**, liste o que
falta e não execute o commit/PR. O gate não julga a honestidade do texto; a
revisão humana do PR julga.

## Comandos

- Setup: `nix develop` (ou `direnv allow`; flake do projeto com Blood 0.0.26
  pinada) e `make hooks` (`.githooks`). Toolchain pinada; trocar de versão
  exige ADR.
- Antes de commit/push/PR: `make gate` (é o portão; não existe commit sem ele).
- Fitness functions: `make check-selftest` — injeta violações em cópia
  descartável e exige que `check_architecture.sh` reprove.
- Segredos/ambiente: `make secrets` — varre o índice rastreado.
- Antes de inventar sintaxe: `blood guide`, `blood guide std`, `blood guide list`.
- Testes: `blood test` — headless, sem setup manual, sem credencial.
- Checagem completa: `make check` = `blood check && blood test && blood lint`
  + checagens de fronteira/caps/legibilidade (alvo: < 60 s).
- Rodar: `blood run calc.ui.main`.

Rodar `make check` antes de declarar qualquer tarefa concluída. Depois de
editar Blood: `blood check` e `blood test` (ambos sincronizam do disco).

## Versionamento e repositório público (a partir do 0.1.0)

- **Toda modificação depois do 0.1.0 precisa ser versionada**: branch +
  commit(s) + PR, e a versão SemVer dos pacotes afetados (`version:` em
  `package.blood`) sobe junto (`0.1.0` → `0.1.1` correção, `0.2.0` recurso).
  Mudança só no working tree não conta como entregue.
- O repositório é **público**: nunca commitar segredos, tokens, chaves, `.env`,
  credenciais, dados pessoais/sessões reais nem saída de execução com dados do
  usuário. `.gitignore` cobre `.env*` (exceto `.env.example`), `*.pem`,
  `*.key`, `secrets/` e `*session.json`; isso é barreira mínima, não licença
  para descuido.
- Se um segredo entrar em commit, trate como vazado: remova do histórico,
  rotacione a credencial e registre no PR; não basta apagar no commit seguinte.
- Antes de cada commit: `git status --short` e `git diff --cached` revisados,
  `make gate` verde (inclui `make check` e a evidência em `docs/gates/`) e
  nenhum gerado/local (`.direnv/`, `.blood/`, `result`, `session.json`) no
  índice.
- Commits em Conventional Commits (`feat:`, `fix:`, `docs:`, `refactor:`,
  `test:`, `chore:`); PR descreve o que foi verificado e cita achados `BF-N`/
  `RE-N`/`RC-N` em aberto.

## Experimento da linguagem Blood (ADR-0003)

- Antes de usar um recurso do Blood no código: ele está em
  `docs/blood-coverage.md`? Se não, acrescentar a linha (recurso, onde, teste)
  antes do código. Recurso só passa a `coberto` quando tem módulo + teste.
- Todo bug, limitação, estranheza de API ou atrito de ergonomia vira uma
  entrada `BF-N` em `docs/blood-findings.md` (versão, repro mínimo, esperado,
  obtido, impacto) **antes** do contorno. Contorno no código cita `BF-N`.
  Nada de contorno silencioso.
- O relatório de cada fatia informa o tempo de `blood check` e `blood test`
  (incremental, uma linha mudada; alvos provisórios: check ≤ 1 s, suíte ≤ 30 s).
- Fora do experimento (não exercitar sem ADR novo): FFI/C, WebAssembly,
  concorrência, macros/geração de código.
- Fora da v1 (não começam sem a checklist pedir): unidades, catálogo grande de
  constantes, autocompletar, docks, abas, bitfield, simbólico, plots, gama/`erf`.

## Contextos e fronteiras (ADR-0001, ADR-0002)

| Pacote / namespace | Contexto | Padrão | Suíte | Pode depender de |
|---|---|---|---|---|
| `pkg/number` `calc.number` | núcleo: aritmética decimal, transcendentais, formatação | domínio puro, sem I/O | pirâmide + vetores contra oráculo | — |
| `pkg/expr` `calc.expr` | núcleo: léxico, parser, AST | domínio puro | pirâmide | — |
| `pkg/eval` `calc.eval` | núcleo: avaliação, ambiente, builtins, constantes, formatação | domínio puro | pirâmide | `calc.expr`, `calc.number` |
| `pkg/session` `calc.session` | suporte: sessão, histórico, JSON, XDG | transaction script com borda de Fs | fluxo com `MemFs`/`TempDir` | `calc.eval` |
| `pkg/ui` `calc.ui` | interface: TUI no terminal (`pkg/tui`), entrada, histórico | camadas mínimas | FT `tui.TestApp` headless + fumaça | `calc.eval`, `calc.session`, `tui`, `terminal`, `ui.tokens`, `ui`, `ui.app` |

- A aresta fora dessa tabela ou um ciclo entre pacotes é proibido; a falha cita
  ADR-0001.
- Nenhum pacote `calc.*` escreve C/`extern service`: o motor numérico é Blood
  puro. `calc.ui` pode declarar `ffi: Ffi {}`/`allow_ffi` só nas deps oficiais
  `tui`/`terminal` (v1, zero `c_sources`; BF-1) ou `ui`/`ui.app` (quando BF-1
  sair). `calc.ui` nunca chama `calc.number` direto; fala com `calc.eval`, que
  fala com `Num`/`Error`.
- `calc.number`, `calc.expr`, `calc.eval`: `caps: []`. `calc.session`:
  `[.Fs, .Env]` no máximo. `Net` e `Process` proibidos em todo o workspace.
- Unidades, constantes e funções são dados dentro de `calc.eval`; pacote novo
  só com ADR.
- Regra de negócio do núcleo (precedência, arredondamento, formatação,
  comportamento de função) que não está escrita: perguntar, não inferir.

## Linguagem

| Termo | Significado | Não usar |
|---|---|---|
| `Expression` | texto que o usuário digita (entrada bruta) | `formula`, `input` |
| `Ast` | árvore produzida pelo parser | `node`, `tree` |
| `Value` | resultado de avaliar: `Num` (e, depois, unidade) | `result` genérico |
| `Num` | número decimal de `calc.number` (50 dígitos por padrão) | `float`, `number` |
| `Environment` | variáveis e definições do usuário na sessão | `context`, `scope` |
| `HistoryEntry` | linha de expressão + resultado formatado | `record`, `item` |
| `Session` | abas, histórico e ambiente persistíveis | `document`, `workspace` |

- Termo novo do domínio: perguntar o nome e acrescentar aqui antes do código.

## Estilo de código

- Funções: 4–20 linhas; teto duro 40. Arquivos: abaixo de 500 linhas.
- Uma responsabilidade por módulo. Uma coisa por função.
- Nomes específicos e grepáveis; proibidos: `data`, `info`, `handler`,
  `manager`, `helper`, `utils`, `process`, `service`, `base`, `common`.
- Tipos explícitos em toda função `pub`. Sem duplicação de regra.
- Early return / pattern matching em vez de if aninhado; máximo 2 níveis.
- `fails` tipado para erro esperado (entrada inválida, divisão por zero,
  domínio de função) com valor/limite na mensagem; trap (`assert`, overflow,
  índice) só para bug. `needs` declara todo serviço usado.
- Siga `blood guide style`, `blood guide naming`, `blood guide ownership`,
  `blood guide traps` (sem imports; caminho completo; `let` mutável; `.len()`).

## Comentários

- Não apagar comentário de proveniência em refactor: ele carrega o porquê.
- Escrever o PORQUÊ, não o QUÊ. Citar ADR, issue ou commit quando a linha
  existe por causa de uma decisão/limitação específica (ex.: dígito de guarda
  exigido por um caso difícil de arredondar no ADR-0002).

## Ciclo de mudança (TDD)

1. Vermelho: um teste, um comportamento, nomeado pelo comportamento; rodar e
   ver falhar NA ASSERÇÃO (erro de compilação/carregamento não conta).
2. Verde: o mínimo que passa, sem editar o teste. Rodar a suíte inteira.
3. Refatorar com a suíte verde; depois `make check` e commit.

- História com teste funcional: escrito primeiro; na UI, via
  `ui.Window.headless`/`ui.FakeShell`. Vermelho por vários ciclos internos só
  com falha esperada estrita e motivo nomeando a história; um por vez.
- Bug: primeiro o teste de regressão que reproduz, visto falhando; depois a
  correção.
- Antes do commit: erro deliberado (versão errada plausível) tem que derrubar
  algum teste; se não derruba, falta teste.
- O relatório mostra a linha de falha do vermelho e o resumo do verde.
- Proibido para ficar verde: enfraquecer asserção, `skip`/`@skip`, apagar ou
  renomear teste para fora da coleta, dublê do próprio sujeito, `try/catch`
  engolindo falha, espera fixa, aumento de prazo sem declarar.

## Revisão antes do PR

- Todo diff: `code-audit` em modo auditoria, conferindo o vermelho dos testes
  novos em cópia descartável. Resultado registrado em `docs/gates/<branch>.md`
  e no PR; sem isso o PR é draft (ver Gate de entrega).
- Diff que toca `pkg/number`, fronteira de ADR ou persistência: antes,
  `revisao-de-codigo` no nível da sessão (nunca abaixo de high) e
  `revisao-engenharia`; achados plausíveis vão à auditoria com evidência.
- Revisão em contexto separado (subagente/outra sessão) recebe diff,
  especificação e ADRs, nunca o raciocínio de quem implementou.
- Achado não se corrige sem o sim do humano.

## Testes

- F.I.R.S.T; sem relógio real nem semente aleatória não fixada.
- Núcleo puro (`calc.expr`, `calc.eval`, `calc.number`): sem dublê; vetores de
  referência com gerador e procedência em `pkg/number/oracle/` e property tests
  (`pkg/verify`) para invariantes (round-trip, leis, pós-condições). Vetor novo
  entra com gerador e versão do oráculo; o produto nunca chama o oráculo.
- Bordas (Fs, XDG): `std.sys.MemFs`/`TempDir`; nunca a home real.
- UI: teste funcional headless pela janela em memória; não testar pixel a
  pixel; fumaça visual manual quando necessário.
- Não testar constante nem texto literal de template.
- A suíte inteira roda em menos de 60 s (provisório). Passou disso, é bug de
  teste.

## Refatoração

- Dois chapéus: nunca refatorar e mudar comportamento no mesmo commit.
- Suíte verde antes e depois, sem alterar asserção; `refactor:` não toca em
  testes, exceto renome/movimentação.
- Passos pequenos, suíte a cada passo; quebrou, desfaz o último passo.
- Editar o arquivo existente; proibido regenerar arquivo inteiro.
- Trecho sem teste: teste de caracterização antes.
- Só nos arquivos que a tarefa já toca; refatoração maior vira tarefa própria.

## Dependências

- Dependência nova exige ADR. Nunca instalar pacote imperativamente no host.
- Blood: só pacotes oficiais da toolchain pinada (`tui`, `terminal`,
  `ui.tokens`, `ui`, `ui.app`, `verify` em `test_deps`). Nada de
  `std.crypto`/TLS (não auditados; o app não usa rede). Atrito de toolchain
  vai para `docs/blood-findings.md` (BF-N) antes do contorno; ex.: BF-1.
- Sem C/FFI nos pacotes `calc.*`. Oráculo de teste (Python `mpmath`/SpeedCrunch)
  só gera vetores fora do produto, com versão pinada; nunca entra em build nem
  em runtime.

## Segurança (modelo de ameaça)

- Ativo: histórico/sessões salvas (podem conter números pessoais) e config.
- Atacante 1 — outro usuário local, backup ou sincronização lendo arquivos:
  `os.umask(0o077)` no ponto de entrada antes de criar arquivo (BF-2: Blood
  0.0.26 não expõe `umask` público e `calc.*` não pode `extern service`; o
  contorno são os modos explícitos `0700`/`0600` em cada criação e a recusa em
  `load`); diretório de dados `0700`; arquivos `0600`; arquivo existente com
  permissão mais aberta é corrigido ou recusado (nunca usado em silêncio).
  Provado por teste (exceto o `umask` global, BF-2).
- Atacante 2 — expressão colada ou arquivo de sessão hostil: todo texto de
  fora passa por teto de bytes, teto de tokens e profundidade de parse;
  resultado limitado a `MAX_DIGITS = 250` (mesmo teto do SpeedCrunch) e a
  limites de expoente definidos em `calc.number`;
  operandos que explodem (fatorial, potência, aninhamento de funções) são
  validados antes de chamar o motor e cada expressão tem teto de chamadas de
  função (`MAX_EVAL_CALLS`); JSON de sessão tem teto de bytes e tipos
  verificados antes do parse. Nada de rede/processo (`caps: []`), nenhum
  conteúdo de expressão/resultado em log.
- Aceito conscientemente: processo com o mesmo UID (degrau 3) e root (degrau 4)
  leem os arquivos; o app não guarda segredo/credencial e não há sincronização.
  Se um dado secreto entrar em escopo, decisão nova com ADR.

## Logging e erro

- Erro esperado volta em `fails` tipado e vira mensagem na UI; nunca imprimir
  segredo. Não logar expressão nem resultado em produção.
- `dbg()` só em desenvolvimento/teste (some no build release).
- Sem telemetria.

## Estrutura

```
AGENTS.md
LICENSE                        GPL-3.0-or-later
docs/adr/                      ADR-0001, ADR-0002, ADR-0003, README.md
docs/blood-coverage.md         checklist de recursos do Blood exercitados
docs/blood-findings.md         diário de atrito do Blood (BF-N)
flake.nix  flake.lock  .envrc  Makefile
pkg/number/                    calc.number: Decimal, transcendental, arredondamento
  oracle/                      gerador de vetores + vetores de referência (fora do produto)
pkg/expr/                      calc.expr: tokens, lexer, parser, Ast
pkg/eval/                      calc.eval: Value, Environment, builtins, formatação
pkg/session/                   calc.session: Session, HistoryEntry, JSON, XDG
pkg/ui/                        calc.ui: entry main, TUI (pkg/tui), entrada, histórico
```

Testes moram em `*_tests.blood` irmão do arquivo; caminho previsível:
`pkg/<contexto>/<modulo>.blood` ↔ `pkg/<contexto>/<modulo>_tests.blood`.
