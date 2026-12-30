# Cobertura da linguagem Blood

Checklist de recursos que o experimento (ADR-0003) quer exercitar com código de
produção + teste. Uma linha por recurso. Recurso novo do Blood entra aqui antes
de ser usado; recurso marcado `coberto` precisa de módulo e teste verificáveis.

Toolchain: Blood 0.0.26 (`blood guide list` para os tópicos).

| Recurso do Blood | Onde será exercitado | Teste | Status |
|---|---|---|---|
| Tipos explícitos, `let` mutável, inferência local | `pkg/number/decimal.blood`, `arith.blood` | `decimal_tests.blood` (17 testes) | coberto |
| `struct`/`enum` + `@derive(Copy, Eq, Show)` + `match` exaustivo | `Decimal`/`CalcError`, AST/`ParseError`, `match` sobre AST e operadores em `calc.eval` | `decimal_tests.blood`, `expr_tests.blood`, `eval_tests.blood` | coberto |
| `Option`/`Result`, `?`, `??`, `try`/`catch`, `fail` tipado | `calc.number` e `calc.expr` (`ParseError` tipado com posição) | testes de `DivByZero`, `Malformed`, `Overflow`, erros de parse e `Option` em `error_of` | coberto |
| `needs`/`fails`/`provide` (efeitos e camadas de teste) | `calc.number`/`expr`/`eval` (`fails`/`?`), `calc.ui.main` (`provide` do host TUI); `calc.session` (Fs) e `MemFs` pendentes | erros tipados nos 3 pacotes; `provide` só compila no main | parcial |
| `caps` e manifesto de pacote/workspace | `workspace.blood`, `pkg/*/package.blood` | `tools/check_architecture.sh` no `make check` | coberto |
| Ownership: `view`, `move`, `mut` no call site, `defer`/`errdefer` | `pkg/number` (`mut` em `Bytes`, parâmetros read, retornos owned) | suíte | parcial (falta `move`/`defer`) |
| Campos `priv` em `struct` público (encapsulamento) | `Decimal` em `pkg/number/decimal.blood` | acessores em `decimal_tests.blood` (`is_integer`, `integer_abs_bounded`) | coberto |
| Tipos lineares | `Decimal`/buffers, se aplicável | teste de liberação | planejado |
| Generics e traits (`T: Ord`, `impl`, operadores via `Eq`/`Ord`) | `Decimal`, comparação, formatação | vetores + propriedades | planejado |
| Closures e callbacks (`fn` vs closure) | `calc.ui` (closures em `tui.run` e captura mutável no `TestApp.draw`), `pkg/verify` | `ui_tests.blood` (FT); property ainda não | parcial |
| `Vec`, `Map`, `str`/`view str`, `std.bytes.Bytes`/`Reader` | `Vec<u8>` e `Bytes` em `pkg/number` | `decimal_tests.blood` | parcial (falta `Map`/`Reader`) |
| `std.bigint.BigInt` e/ou pernas próprias em `Vec` | pernas próprias em `Vec<u8>` em `pkg/number` | 213 vetores de oráculo | coberto (pernas próprias; `BigInt` não usado) |
| `std.json` encode/decode (`@derive(std.Json)`) | `calc.session` | round-trip de sessão | planejado |
| `std.r#test.TempDir`/`MemFs`, seeds e fuzz (`blood test --fuzz`) | `calc.number`, `calc.expr` | suíte inteira | planejado |
| `pkg/verify` (property, shrinking, replay) | invariantes de `Decimal` e parser | `make check` | planejado |
| `pkg/tui` (`tui.View`, `TextInputState`, `tui.TestApp`) + teste headless | `calc.ui` | `ui_tests.blood` (FT) | coberto (janela nativa `pkg/ui` adiada por BF-1) |
| `blood bench` e `@budget`/contadores de alocação | `calc.number` (+, *, /, sqrt) | `make check`/CI | planejado |
| Diagnósticos: `blood check`, `lint`, `map`, `show`, `profile` | relatório de cada fatia | revisão | planejado |
| Mensagens de erro do compilador (legibilidade do diagnóstico) | diário de atrito | revisão | planejado |

Fora do experimento (não conta como cobertura): FFI/C, `extern service`,
macros/geração de código, WebAssembly, concorrência (`std.tasks`/canais) — só
entram se um objetivo específico os pedir em ADR novo.

## Notas de execução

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
