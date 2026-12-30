# Gate de entrega — feat/session-e-re3

## Vermelho

Base `main` (`28feacf`) em cópia descartável com os testes novos de
`pkg/number`: 3 falhas de asserção — `rem with huge exponent gap returns
Overflow instead of padding (RE-3)` (`decimal_tests.blood:248`), `rem enforces
MAX_ALIGN_GAP boundary (RE-3)` (`:316`) e `to_str counts the sign in
MAX_FORMAT_CHARS (RE-4)` (`:269`, retornava 4097 chars). `pkg/session` não
existe na base: os testes de sessão não têm vermelho em base (ausência de API)
e foram provados por mutação no head (ver abaixo e no `code-audit`). Os testes
de valor de `add`/`sub` distantes passam na base — o defeito era custo de
padding/alocação, não valor (exceção declarada da seção 4.3 do `code-audit`,
ver Pendências).

## Erro deliberado

Mutações em cópias descartáveis no head, todas derrubando teste:
`TooLarge` desativado (`save refuses oversized...`), checagem de modo de
`load` desativada (`load refuses loose file...`), `check_dir_mode(parent)`
removido (`load refuses file in loose parent...`), `XDG_DATA_HOME` relativo
aceito (`default_file honors absolute...`), `HOME` relativo aceito
(`default_file rejects relative HOME`), `ReadNonBlockNoFollow`→`ReadNonBlock`
(`load refuses symlink as file and as parent dir`), `exact_tie` desativado e
`round_tie(up=true)` fixo (`far-apart exact tie...`), `ensure_gap` `>`→`>=`
(`rem enforces MAX_ALIGN_GAP boundary`), `sign_len = 0`
(`to_str counts the sign...`). `tools/check_selftest.sh` continua com
`SELFTEST ok: 12 casos (1 verde + 11 violacoes reprovadas)`.

## make check

`make check` verde: `blood check ok`; 58 testes (`picked=58 passed=58
failed=0`; number 23, expr 9, eval 9, session 14, ui 3); `blood lint` 0
achados; `tools/check_architecture.sh` ok. Tempos medidos (1 linha mudada):
`blood check` 55 ms; `blood test` 363 ms. `make secrets` ok depois do
`git add`. Fumaça manual TUI reproduzida por PTY (`script -qec 'blood run
calc.ui.main'`, esperando 4 s antes de digitar `1+2*3` + Enter): tela mostrou
`1+2*3 = 7`, saiu 0 com Ctrl-C.

## Revisão de código

`revisao-de-codigo` em contexto separado no diff `main..árvore` (snapshot
antes dos ajustes): 8 achados, todos corrigidos com teste — `RC-1` (`add_far`
para maior com >prec dígitos e empate exato via `exact_tie`/`round_tie`),
`RC-2` (`Error.TooLarge` no `save`), `RC-3` (ancestrais com `make_dir_all` e
folha `0700`), `RC-4` (`XDG_DATA_HOME` relativo ignorado), `RC-5` (testes de
`default_file`, teto, UTF-8 inválido, tipo JSON errado), `RC-6` (tempos na
checklist), `RC-7` (linhas de cobertura/ownership), `RC-8`
(`base`→`data_home`).

## Revisão de engenharia

`revisao-engenharia` no mesmo diff: veredito **Pedir ajustes** com 5 achados,
todos corrigidos com teste — `RE-1` (`load` valida pai com `check_dir_mode`
exigindo `.Dir`/sem bits 077, abre com `ReadNonBlockNoFollow`, valida
`stat_fd` `.File`/`0600` e lê com `read_regular_bounded_fd`), `RE-2` (`HOME`
relativo recusado com `InvalidPath`), `RE-3` (testes de empate/sinal
half-even e borda `MAX_ALIGN_GAP` 1024/1025, mais pai frouxo), `RE-4`
(`to_str` conta o sinal no `MAX_FORMAT_CHARS`), `RE-5` (notas da checklist).
Recursos: auditoria não achou caminho restante de padding até 200k em
`add`/`rem`.

## Code audit

`code-audit` (modo auditar, read-only) no diff `28feacf..árvore`:
conclusão **correções necessárias** antes de commit/PR por achados de
processo/teste, nenhum defeito funcional demonstrado — `A-1` symlink sem
teste (corrigido: teste final/pai + mutação `NoFollow` derruba), `A-2` testes
de valor de `add` distante passam na base e borda 51/52 não observável por
valor (declarado; 182 casos ad hoc contra Python `decimal` prec=50
half-even passaram no snapshot), `A-3` contagem `17→23` em
`docs/blood-coverage.md` (corrigida), `A-4` nota sobre oráculo (ajustada para
verificação ad hoc, não vetor persistido). Alegações C1–C10 confirmadas
(C11 fumaça TUI: reproduzida com PTY nesta entrega). Vermelho na base: 3
falhas de asserção em `pkg/number`; sessão provada por mutação/leitura.

## Pendências

- `A-2`: testes de valor de `add` distante não distinguem fast path de
  padding antigo (exceção declarada da seção 4.3); prova de custo/alocação
  fica para tarefa com bench (`RE-3` residual só de performance teórica).
- `calc.session` ainda não está ligado à UI (`calc.ui` continua em memória);
  integração e `os.umask(0o077)` no ponto de entrada ficam para a próxima
  fatia.
- `MemFs`/fuzz em `calc.session` e `pkg/ui` nativo (BF-1) seguem parciais/
  adiados; CI do GitHub não rodou neste ambiente.
- Versões: `calc.number` 0.1.0→0.1.1; `calc.session` novo 0.1.0; demais
  pacotes inalterados.
