# Cobertura da linguagem Blood

Checklist de recursos que o experimento (ADR-0003) quer exercitar com código de
produção + teste. Uma linha por recurso. Recurso novo do Blood entra aqui antes
de ser usado; recurso marcado `coberto` precisa de módulo e teste verificáveis.

Toolchain: Blood 0.0.26 (`blood guide list` para os tópicos).

| Recurso do Blood | Onde será exercitado | Teste | Status |
|---|---|---|---|
| Tipos explícitos, `let` mutável, inferência local | `pkg/number/decimal.blood`, `arith.blood` | `decimal_tests.blood` (23 testes) | coberto |
| `struct`/`enum` + `@derive(Copy, Eq, Show)` + `match` exaustivo | `Decimal`/`CalcError`, AST/`ParseError`, `match` sobre AST e operadores em `calc.eval` | `decimal_tests.blood`, `expr_tests.blood`, `eval_tests.blood` | coberto |
| `Option`/`Result`, `?`, `??`, `try`/`catch`, `fail` tipado | `calc.number` e `calc.expr` (`ParseError` tipado com posição) | testes de `DivByZero`, `Malformed`, `Overflow`, erros de parse e `Option` em `error_of` | coberto |
| `needs`/`fails`/`provide` (efeitos e camadas de teste) | `calc.number`/`expr`/`eval` (`fails`/`?`), `calc.ui.main` (`provide` TUI), `calc.session` (`needs { Fs, Env }` + testes `provide { Host, Env.Fixed }`) | `session_tests.blood` (permissões, `default_file`) + erros tipados | coberto (`MemFs` na linha de TempDir) |
| `caps` e manifesto de pacote/workspace | `workspace.blood`, `pkg/*/package.blood` | `tools/check_architecture.sh` no `make check` | coberto |
| Ownership: `view`, `move`, `mut` no call site, `defer`/`errdefer` | `pkg/number`, `pkg/session` (`move f`, `defer close_quiet/close`) | suíte | coberto |
| Persistência atômica e permissões (`AtomicFile`, `Fs.lstat`/`stat_fd`/`open(NoFollow)`/`read_regular_bounded_fd`/`create_dir_mode`; `set_file_mode` em `write_private` dos testes) | `pkg/session/session.blood` | `session_tests.blood` (17 testes) | coberto |
| `std.sys.Env.var_non_empty`/`home_dir`, `std.path.parent`/`join`, XDG | `default_file` em `pkg/session/session.blood` | `default_file honors...` em `session_tests.blood` | coberto |
| Campos `priv` em `struct` público (encapsulamento) | `Decimal` em `pkg/number/decimal.blood` | acessores em `decimal_tests.blood` (`is_integer`, `integer_abs_bounded`) | coberto |
| Tipos lineares | `Decimal`/buffers, se aplicável | teste de liberação | planejado |
| Generics e traits (`T: Ord`, `impl`, operadores via `Eq`/`Ord`) | `Decimal`, comparação, formatação | vetores + propriedades | planejado |
| Closures e callbacks (`fn` vs closure) | `calc.ui` (`tui.run`, `TestApp.draw`), `calc.number`/`calc.expr` (closures de `verify.property`) | `ui_tests.blood`, `property_tests.blood` | coberto |
| `Vec`, `Map`, `str`/`view str`, `std.bytes.Bytes`/`Reader` | `Vec<u8>` e `Bytes` em `pkg/number` | `decimal_tests.blood` | parcial (falta `Map`/`Reader`) |
| `std.num`/`std.i64` (`min`/`max`, `div_floor`) e casts inteiros (`to_u64`/`to_i64`/`to_u8`/`to_u32`) | `calc.number` (`sqrt_seed`, `factorial`, limites), `calc.session` | vetores + suíte | coberto |
| `std.bigint.BigInt` e/ou pernas próprias em `Vec` | pernas próprias em `Vec<u8>` em `pkg/number` | 313 vetores de oráculo | coberto (pernas próprias; `BigInt` não usado) |
| `std.json` encode/decode (`@derive(std.Json)`) | `Session`/`HistoryEntry` em `pkg/session/session.blood` | round-trip e JSON inválido em `session_tests.blood` | coberto |
| `std.r#test.TempDir`/`MemFs`, seeds e fuzz (`blood test --fuzz`) | `TempDir` em `calc.session` | `session_tests.blood` (permissões) | parcial (`MemFs`/fuzz pendentes) |
| `pkg/verify` (property, shrinking, replay) | invariantes de `Decimal` (`parse`/`to_str`, comutatividade, cancelamento, `sqrt(x*x)`, recorrência do fatorial) e parser (espaços/parenteses) | `property_tests.blood` (6 em number + 1 em expr) | coberto |
| `pkg/tui` (`tui.View`, `TextInputState`, `tui.TestApp`) + teste headless | `calc.ui` | `ui_tests.blood` (18 testes, FT) | coberto (janela nativa `pkg/ui` adiada por BF-1) |
| `blood bench` e `@budget`/contadores de alocação | `calc.number` (`bench.blood`: add/mul/div/sqrt/factorial; `bench_tests.blood`: `@budget` e `heap_allocs`/`heap_bytes`/`buffer_copies`) | `bench_tests.blood` no `make check`; `blood bench` via `make bench` | coberto |
| Diagnósticos: `blood check`, `lint`, `map`, `show`, `profile` | relatório de cada fatia | revisão | planejado |
| Mensagens de erro do compilador (legibilidade do diagnóstico) | diário de atrito | revisão | planejado |

Fora do experimento (não conta como cobertura): FFI/C, `extern service`,
macros/geração de código, WebAssembly, concorrência (`std.tasks`/canais) — só
entram se um objetivo específico os pedir em ADR novo.

## Notas de execução

- **Fatia 10 — `blood bench`, `@budget` e contadores (`calc.number` 0.2.2, 2026-12-30):**
  `pkg/number/bench.blood` com 5 benchmarks públicos descobertos por
  `blood bench`: `bench_add` (29+29 dígitos alinhados), `bench_mul` (29+29 =
  58 dígitos arredondando), `bench_div` (25/25 dígitos), `bench_sqrt`
  (`sqrt(2)`, 1 dígito) e `bench_factorial` (`100!`, 3 dígitos); parse e
  operação falham por `assert`, sem fallback silencioso por `??`. Baseline
  medido com `blood bench` (-O3; 3 warmups, 15 samples, batch ~5 ms por
  padrão): medianas ~68–73 ns add, ~309–316 ns mul, ~7,6–7,8 µs div,
  ~7,3 µs factorial, ~1,06–1,08 ms sqrt por iteração (variação entre
  execuções; é o custo end-to-end da operação pública, incluindo
  alocação/liberação do resultado e temporários, não só dígitos); `bench`
  total ~1,8 s.
  `pkg/number/bench_tests.blood`: wrapper `@budget(max_heap_allocs: 0,
  max_buffer_copies: 0)` num acessor zero-alocação (`Decimal.digits.len`),
  wrapper `@budget(max_heap_allocs: 32, max_buffer_copies: 8)` em
  multiplicação (caminho positivo apertado: baseline medido 14 allocs / 3
  copies para `parse`+`parse`+`mul`+`to_str`; ~2× de folga), e teste que
  isola `mul` (parse antes dos snapshots) e exige
  `std.perf.heap_allocs`/`heap_bytes`/`buffer_copies` estritamente maiores
  (caracterização do custo atual; ajustar se uma otimização zerar alocação).
  `Makefile` ganhou alvo `make bench`; README documenta.
  Testes: 92→95 (number 38 = 35 + 3; expr 10, eval 12, session 17, ui 18).
  Tempos medidos (após mudança em `bench.blood`): `blood check` 20 ms;
  `blood test` 451 ms com cache quente (~1,1 s sem cache). Mutações em cópia
  descartável: wrapper de orçamento zero com `d.to_str().len()` trap
  `heap_budget_exceeded` em `budget allows zero-alloc accessor` (o `@budget`
  tem dentes); trocar `while b.step()` por `while false` em `bench_add` fez
  `blood bench` reportar 0.00 ns com exit 0 — registrado como BF-3; por isso
  `make bench` não é fitness function sozinho e as medianas > 0 foram
  conferidas manualmente na entrega (comando/resultado no gate; não roda no
  `make gate`).
- **Fatia 9 — `pkg/verify`: property tests no núcleo (2026-12-30):**
  `verify` (oficial da toolchain; `package.lock`) adicionado como `test_deps` de
  `calc.number` e `calc.expr`; versões patch `0.2.1`/`0.1.1`.
  `pkg/number/property_tests.blood`: round-trip `parse`/`to_str` contra valor
  esperado (gerador até 70 dígitos, expoente ±30, zero/`0.000`, sinais `+`/`-`,
  `e`/`E` com sinal, arredondamento half-even calculado à mão no teste),
  `+`/`*` comutativos com o gerador amplo, `(a + b) - b = a` e
  `sqrt(x*x) = |x|` com gerador pequeno exato, recorrência do fatorial em
  `0..=34` (`verify.property`, seeds fixas, 200/150/150/100/100 trials), e
  teste com `verify.check` que viola de propósito, exige witness `Tape` com
  `shrink.replays > 0`, reexecuta o token `bt1_` via `verify.check(replay:)`
  e confirma `seen == 10` (mínimo do shrinkage). `pkg/expr/property_tests.blood`:
  AST igual com espaços e parênteses externos para números, variáveis,
  chamadas `f(...)`, parênteses aninhados, unário com espaço e
  `+ - * / % ^` (150 trials). `tools/check_architecture.sh` remove
  comentários `//` respeitando strings, aceita `name :` com espaço, pareia
  colchetes aninhados e separa `deps:` de produção de `test_deps:` (só
  `verify` com `source: .Blood` oficial); `tools/check_selftest.sh` ganhou
  7 casos (12→19: 3 verdes + 16 violações). Testes 85→92 (number 35 = 29 + 6,
  expr 10 = 9 + 1; eval 12, session 17, ui 18). Tempos medidos (após mudança
  em property tests): `blood check` 347 ms; `blood test` 463 ms; suíte sem
  cache de veredito ~1,1 s. Os 7 testes novos passaram de primeira (lacuna de
  TDD registrada); mutações em cópia descartável (ver gate) derrubam-nos.
- **Fatia 8 — `sqrt`, fatorial e funções no `calc.eval` (2026-12-30):**
  `calc.number` 0.2.0: `Decimal.sqrt` (Newton com seed pelo expoente, precisão
  de trabalho 140 = 90 dígitos de guarda, 12 iterações, round half-even a 50;
  negativo -> `CalcError.Domain`) e `Decimal.factorial` (`MAX_FACTORIAL = 1000`,
  dígitos exatos em `Vec<u8>` e `round_prec` a 50; negativo/fração -> `Domain`,
  >1000 -> `Overflow`). Oráculo Python 3.14.10 `decimal`: gerador ganhou
  `sqrt` (14 fixos + 36 aleatórios) e `factorial` (14 fixos + 36 aleatórios);
  213→313 vetores (os 213 antigos intactos). Testes em arquivos irmãos
  `sqrt_tests.blood` e `factorial_tests.blood` (bordas `1e±100000`, entrada de
  250 dígitos via `parse_prec`, fatorial de inteiro gigante -> `Overflow`,
  `0! = 1`). `calc.eval` 0.2.0: chamadas `sqrt(x)`/`factorial(x)` (aridade 1;
  outro nome/aridade -> `Unsupported`), `Error.Domain` mapeado de
  `CalcError.Domain`, e teto `MAX_EVAL_CALLS = 16` por expressão (chamada 17
  falha `Error.TooManyCalls` antes de avaliar o argumento — fecha o DoS
  `RE-1` de centenas de `sqrt` em árvore balanceada); `calc.ui` 0.3.0 mapeia
  "fora do domínio" e "muitas chamadas na expressão". `calc.expr` inalterado
  (chamadas já existiam). Testes: 74→85 (number 29 = decimal 23 + sqrt 4 +
  factorial 2, expr 9, eval 12, session 17, ui 18). Tempos medidos (1 linha
  mudada): `blood check` 25 ms; `blood test` 439 ms. Vermelho no stub: oracle
  sqrt/fatorial, domínio/limite e builtins falharam por asserção (`0 != 1`
  etc.); detalhes, revisões e mutações no gate da branch.
- **Fatia 7 — `calc.session` ↔ `calc.ui` e BF-2 (2026-12-30):**
  `calc.session` 0.2.0 ganhou `load_or_empty` (ausente = sessão vazia;
  symlink pendente vai para `load` e falha `Io`); `save` cria cada diretório
  ausente da cadeia com `create_dir_mode` 0700 (substitui `make_dir_all`
  sujeito a umask) e mantém arquivo 0600 via `AtomicFile`. BF-2 registrado em
  `docs/blood-findings.md`: Blood 0.0.26 não expõe `umask` público e `calc.*`
  não pode `extern service`, então modos explícitos por criação + recusa em
  `load` são o contorno; AGENTS atualizado. `calc.ui` 0.2.0 (`caps [.Fs,.Env]`,
  dep `calc.session`): `State` guarda `Session`/`session_path`/`session_warning`;
  `State.open`/`open_default` restauram do disco (ausente = vazia; erro de load
  limpa o path e fica só em memória, sem sobrescrever o arquivo); `submit` grava
  a cada Enter e mostra falha sem perder o histórico; `main` usa `open_default`
  (XDG/HOME). Testes: 58→74 (session 17, ui 16; number 23, expr 9, eval 9).
  Tempos medidos (1 linha mudada): `blood check` 35 ms; `blood test` 593 ms.
  `umask 0000` + `blood test calc.session`: 17/17; smoke PTY com
  `XDG_DATA_HOME` temporário: `1+2*3` → `1+2*3 = 7`, `session.json` 0600 em
  dir 0700, reabertura exibiu o histórico. Correções das revisões: `RC-1/RE-5`
  (teste de ausente sem `catch` que engolia falha), `RC-2/RE-1/A-3` (load que
  falha não sobrescreve o arquivo no próximo Enter; `session_warning`
  separado), `RC-3` (symlink pendente recusado), `RC-4` (FTs de JSON inválido,
  UTF-8 inválido, symlink pendente, append em sessão existente e TooLarge),
  `RC-5` (checklist `set_file_mode`), `RE-6` (`State.open("")` com aviso),
  `A-2` (ancestrais privados 0700 em `create_private_chain`). Aceitos como
  dívida declarada: `RE-2` (save síncrono O(n) por Enter e sem teto de
  entradas em memória; fatia de desempenho/bench), `RE-3` (TOCTOU de
  `lstat`/`exists` + load sem lock entre instâncias), `RE-4` (arquivo >1 MiB
  em `load` vira `Error.Io` em vez de `TooLarge`; mensagem na UI é genérica).
- **Fatia 6 — `calc.session` + `RE-3` + fumaça TUI (2026-12-30):**
  `pkg/session` (`calc.session` 0.1.0, `caps: [.Fs, .Env]`): `Session`/
  `HistoryEntry` com `@derive(Eq, Show, std.Json)`, `save` atômico via
  `AtomicFile` com modo `0600` e diretório `0700`, `load` com
  `check_dir_mode` no pai + `open(ReadNonBlockNoFollow)` + `stat_fd` +
  `read_regular_bounded_fd` (recusa `0644`/pai frouxo com
  `UnsafePermissions`), teto `MAX_SESSION_BYTES = 1 MiB`, UTF-8 validado e
  `Error.Json`; `default_file` via `XDG_DATA_HOME` absoluto/HOME absoluto ou
  `~/.local/share`, recusando valor relativo.
  `calc.number` 0.1.1: `MAX_ALIGN_GAP = 1024` (`RE-3`): fast path de
  `add`/`sub` quando |top_a − top_b| ≥ prec+2 e o menor está inteiramente
  abaixo de `big.exp` — cobre `big` com ≤ ou > prec dígitos: empate exato
  (`exact_tie`/`round_tie`, half-even conforme sinal) e não-empate
  arredondam sem padding (`1e100000 ± 1/1e-100000` → `±1e100000`; conferido em teste ad hoc com
  Python `decimal` — não persistido como vetor do oráculo); `rem` recusa gap > 1024 com `Overflow` em vez de
  materializar até 200k dígitos (`1e100000 % 7` → `Overflow`; `1e100 % 7` →
  `4`; borda 1024/1025 testada). `to_str` conta o sinal no
  `MAX_FORMAT_CHARS`.
  Testes: 38→58 (number 23, expr 9, eval 9, session 14, ui 3). Tempos
  medidos (1 linha mudada): `blood check` 55 ms; `blood test` 363 ms.
  Correções da revisão de código: `RC-1` (add far com big>prec e empate
  exato), `RC-2` (`Error.TooLarge` em `save`), `RC-3` (ancestrais +
  `make_dir_all` e folha `0700`), `RC-4` (`XDG_DATA_HOME` relativo
  ignorado), `RC-5` (testes de `default_file`, teto, UTF-8, tipo JSON),
  `RC-6` (estes tempos), `RC-7` (checklist/ownership), `RC-8`
  (`base`→`data_home`). Revisão de engenharia: `RE-1` (load valida pai e
  abre com `NoFollow`/`stat_fd`/`read_regular_bounded_fd`), `RE-2` (`HOME`
  relativo recusado), `RE-3` (testes de empate/sinal e borda do gap
  1024/1025), `RE-4` (sinal no limite de formatação), `RE-5` (notas).
  `code-audit`: `A-1` teste de symlink final/pai adicionado (mutação
  `ReadNonBlockNoFollow`→`ReadNonBlock` derruba o teste); `A-2` declarado:
  os testes de valor de `add` distante também passam na base (o defeito era
  custo de padding, não valor; borda 51/52 não é observável por valor; 182
  casos ad hoc contra Python `decimal` passaram); `A-3` contagem 17→23
  corrigida; `A-4` nota ajustada (conferência ad hoc, não persistida como
  vetor do oráculo).
  Fumaça manual da TUI via pty (`script -qec 'blood run calc.ui.main'`,
  digitando `1+2*3` + Enter): tela mostrou `1+2*3 = 7` e saiu 0 com Ctrl-C.
- **Fatia 5 — correção dos achados da revisão (2026-12-30):** `RC-1/2/3`,
  `RE-1/2/5/6/7` corrigidos com testes de regressão (23→35 testes; depois
  A-2 fechou lacunas: 38 testes no total — number 17, expr 9, eval 9, UI 3).
  Tempos medidos (1 linha de comentário mudada): `blood check` 40 ms;
  `blood test` 344 ms. Limites:
  `MAX_INPUT_BYTES = 8192`, `MAX_TOKENS = 4096`, `MAX_DEPTH = 64` (agora em
  `parser.blood`), `MAX_EVAL_DEPTH = 256`; `Decimal` com campos `priv` e
  acessores (`is_integer`, `is_negative`, `integer_abs_bounded` com guarda
  contra overflow de i64); `ensure_exp` no parse pós-normalize, `round_prec`,
  `add/sub/mul/div/rem`; `to_str` científico acima de `MAX_FORMAT_CHARS = 4096`;
  `MAX_EXP` único consumido pelo avaliador; FT de erro na UI. `RE-3` (gap de
  expoente em `add`/`rem`) segue como dívida declarada. Revisão de código do
  diff: apenas `RC-1` de regra (linha de campo `priv` na checklist) — corrigido.
  Revisão de engenharia: `RE-1` (overflow de `integer_abs_bounded` perto de
  `i64::MAX`, inalcançável pelo app) e `RE-2` (testes de overflow em
  `div`/`rem`) — corrigidos com teste de fronteira e mutação. Vermelho na base
  (`4f66f60`, cópia descartável): 5 testes de regressão falharam na asserção.
- **Fatia 4 — `pkg/ui` (`calc.ui`, 2026-12-30, com BF-1):** a primeira tentativa
  foi a janela nativa `pkg/ui` (fontes `ui`/`ui.app` oficiais via `blood pkg
  add`); o `blood check` passou, mas `blood test`/`blood build` falharam no
  link nativo do pacote externo `ui` — **BF-1** registrado em
  `docs/blood-findings.md` (headers do clang do NixOS fora dos roots de sistema
  aceitos pelo confinamento de pacote externo do Blood 0.0.26). Contorno
  registrado antes da troca: a v1 usa `pkg/tui` (`tui`, `terminal`,
  `ui.tokens`; `blood pkg lock` confirma `0 c_sources`), com
  `TextInputState`/`tui.text_input` no `draw`, `on_key` tratando
  `terminal.Event.Key` e `tui.TestApp` headless no FT. TDD: o FT
  `enter evaluates expression and appends history` ficou vermelho no stub
  (`0 != 1`), depois de `submit` chamar `calc.eval.evaluate_in` e formatar
  `expressão = resultado` ficou verde; o `provide` do host TUI no `main` só foi
  verificado por `blood check` (fumaça manual do terminal real fica para a
  próxima sessão). Erro deliberado (`Submit` devolvendo `tui.Action.None` sem
  chamar `submit`) reprovou o FT; restaurado. `blood lint` pediu `@derive(Copy)`
  em `Msg` e removeu `needless_clone`; 0 achados. Suíte total: 23 testes;
  tempos (1 linha mudada): `blood check` 16 ms, `blood test` 292 ms (o teste
  TUI é o mais lento até aqui). `ui_tests.blood` é FT de tela capturada
  (`app.contains("1+2*3 = 7")`) além do estado.
- **Fatia 3 — `pkg/eval` (`calc.eval`, `caps: []`, deps `calc.expr` +
  `calc.number`, 2026-12-30):** `Value` (encapsula `Decimal`), `Environment`
  (`Map<str, Value>`), `evaluate`/`evaluate_in`, erros tipados `Error`
  (parse, número, `DivByZero`, `Overflow`, `UnknownVariable { name }`,
  `ExponentNotInteger`, `Unsupported`). Ciclos TDD: `1+2*3` vermelho no stub
  → avaliação de número/binárias/unário verde; variável + `UnknownVariable`
  vermelhos no stub → verde; `%` e `^` + erros tipados vermelhos (`Error` sem
  variante `ExponentNotInteger` e depois `Unsupported`) → verde. `%` implementado
  como resto exato em `calc.number` (`Decimal.rem`, sinal do dividendo);
  `^` só com expoente inteiro, via quadratura repetida com `Decimal.mul` (50
  dígitos arredondados a cada passo — vetores de oráculo de potência ficam
  pendentes para trocar por `Decimal.pow` da Fase 1 do ADR-0002).
  Erro deliberado (sinal do resto vindo do divisor) reprovou o teste de `%`;
  restaurado. `blood lint` pegou `EvalError` → `Error` (regra
  `lex_stutter_error`, `calc.eval.Error`); renomeado. Suíte total: 22 testes;
  tempos (1 linha mudada): `blood check` 31 ms, `blood test` 104 ms.
- **Fatia 2 — `pkg/expr` (`calc.expr`, `caps: []`, 2026-12-30):** AST
  recursivo (`Number`, `Variable`, `Unary`, `Binary`, `Call`), lexer com tokens
  `Copy` guardando intervalo no texto (só o parser clona `src[a..b]`), parser
  descendente recursivo com a gramática da v1. Ciclos TDD: `1+2*3` vermelho no
  stub → lexer + `+ *` verde; parênteses/unário/potência (`^` à direita,
  `-2^2`, `2^-3`) vermelhos com `ParseError` → verde; identificadores/chamadas e
  erros com posição/kind vermelhos → verde. O teste de associatividade à
  esquerda de `-` e `/` passou de primeira (já vinha do laço do ciclo 1) —
  registrado. Erro deliberado (`parse_primary` no expoente em vez de
  `parse_unary`) reprovou `power is right associative and accepts unary
  exponent`; restaurado verde. Suíte total: 16 testes; `blood lint` 0 achados;
  `check_architecture.sh` verde; tempos (1 linha mudada): `blood check` 22 ms,
  `blood test` 118 ms.
- **Fatia 1 — esqueleto + de-spike do `Decimal` (2026-12-30):** workspace
  Blood com `pkg/number` (`calc.number`, `caps: []`), `flake.nix` com Blood
  0.0.26 (confirmado `nix develop -c blood --version`), `Makefile` (`make check`
  = `blood check` + `blood test` + `blood lint` + `tools/check_architecture.sh`)
  e `LICENSE` GPL-3.0-or-later. Ciclos TDD no de-spike: parse/round → vermelho
  na asserção → verde; `+`/`-` → vermelho → verde; `*` → vermelho → verde;
  `/` → vermelho → verde. Suíte: 9 testes, 213 vetores de oráculo no total;
  erro deliberado (empate half-even sempre para cima) reprovou 2 testes
  (`add` e `parse`). Tempos medidos (uma linha de comentário mudada):
  `blood check` 21 ms; `blood test` 113 ms aquecido. `blood lint` sem achados;
  `tools/check_architecture.sh` verde depois de dividir as funções que
  passavam de 40 linhas. Os 4 primeiros comportamentos sem teste novo (erros de
  parse/divisão) foram escritos depois da implementação e passaram de primeira
  — registrado como lacuna de TDD na próxima fatia.
- **Spike descartável `Decimal` (2026-12-30, `/tmp/opencode/spike_decimal`, não
  mergeado):** `Decimal` em Blood puro com dígitos `Vec<u8>` base 10
  (MSD primeiro), `exp: i64`, parse/formatar, normalizar, arredondamento
  half-even a 50 dígitos, `+ - * /`; 213 vetores gerados com Python 3.14.10
  (`decimal`, `Context(prec=50, ROUND_HALF_EVEN)`) — 213/213 batem; 4 testes
  verdes; erro deliberado (`> 5` → `> 6` no arredondamento) reprovou 9 vetores.
  Tempos medidos: `blood check` incremental 28–33 ms; `blood test` (4 testes
  nativos) ~205 ms na execução aquecida, 426 ms na primeira.
  Recursos exercitados no spike (ainda **não** contam como coberto, o código
  será reescrito pelo ciclo TDD): `Vec`, `str.byte`, `std.bytes.Bytes`,
  `Option`/`Result` via `try`/`catch`, `fails`/`?`, `@derive`, loops,
  `assert`, `dbg`. Nenhum `BF` registrado (diagnósticos do `blood check`
  corretos nas 4 recusas iniciais). Arquivo do spike passou de 500 linhas
  (523): entra dividido ao reescrever em `pkg/number`.
