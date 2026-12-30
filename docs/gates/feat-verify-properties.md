# Gate de entrega — feat/verify-properties

## Vermelho

Fatia de testes/verificação: os 7 testes novos (`property_tests.blood` em
`pkg/number` e `pkg/expr`) passaram de primeira — lacuna de TDD registrada em
`docs/blood-coverage.md`. Prova de regressão por mutação em cópia descartável
`/tmp/opencode/mut-final9b` (e auditoria), todas falhando na asserção do
`verify.Proof.assert_ok` com `custom:falsified`/replay token: `m1` `sqrt` sem
iterações (`while i < 12` → `while i < 0`) derruba `property: sqrt(x*x)
returns |x|` (`decimal_sqrt_square`); `m2` lexer sem espaço ASCII derruba
`property: whitespace and outer parentheses preserve AST` (`parser_whitespace`);
`m3` `parse_prec` ignorando o sinal (`neg = true` → `neg = false`) e `m4`
ignorando o expoente (`total = exp10 - m.frac` → `-m.frac`) derrubam
`property: parse/format round trip` (`decimal_round_trip`, trial 1/2);
`m5` `round_prec` nunca subindo (`up = false`) também derruba
`decimal_round_trip`; auditoria ainda mutou `arith` (`neg: a.neg` → `b.neg`)
derrubando `property: add and mul are commutative` e `factorial` (`k <= n` →
`k < n`) derrubando `property: factorial(n) equals factorial(n-1)*n`. Na base
`main` os arquivos de property tests nem existem/compilam (dependência
`verify` em `test_deps` ausente), então a regressão é provada por mutação.

## Erro deliberado

Erro deliberado do ciclo: trocar `parse_prec` para ignorar o sinal do número
manteve o round-trip antigo (idempotência) verde, expondo `RC-1`; a propriedade
reescrita contra valor esperado passou a reprovar na asserção (`replay
bt1_18_decimal_round_trip_...`). Restaurado, 92/92 verdes. Fitness functions:
`tools/check_architecture.sh` agora remove comentários `//` respeitando
strings, aceita `name :`, pareia colchetes aninhados e valida `test_deps`
(só `verify` com `source: .Blood` oficial); `make check-selftest` →
`SELFTEST ok: 19 casos (3 verdes + 16 violacoes reprovadas)`.

## make check

Snapshot final: `nix develop -c make check` verde — `blood check` ok;
`blood test`: 92/92 (`number 35 = 29 + 6`, `expr 10 = 9 + 1`, `eval 12`,
`session 17`, `ui 18`); `blood lint` 0 achados; `tools/check_architecture.sh`
ok. `BLOOD_NO_VERDICT_CACHE=1 blood test`: `picked=92 executed=92 passed=92
failed=0`. `make check-selftest`: 19 casos; `make secrets` ok. Tempos
medidos após mudança em property tests: `blood check` 347 ms; `blood test`
463 ms; suíte sem cache de veredito ~1,1 s (medição da auditoria; a máquina
varia, condição declarada). `verify 0.1.0` oficial no `package.lock`
(`5e39bf1df33b`, `test_only: true`); bumps patch number 0.2.1, expr 0.1.1.

## Revisão de código

Revisão em subagente separado no diff: `RC-1` (médio) round-trip só provava
idempotência — corrigido com gerador `GenDecimal` e valor esperado calculado
manualmente (`prop_round_up`/`prop_inc_msd` half-even, independente de
`round_prec`), comparando `parse(text).to_str() == expected.to_str()`;
`RC-2` (baixo/médio) gerador pequeno/limitado — ampliado: number até 70
dígitos, expoente ±30, zero/`0.000`/`-0e5`/`+0.0`, sinais `+`/`-`, `e`/`E`
com sinal, comutatividade com gerador amplo, fatorial 0..34, sqrt com
gerador exato incluindo zero/`0.x`; expr ganhou número/variável/chamada
`f(...)`/parênteses aninhados/`+ - * / % ^` e unário com espaço; `RC-3`
(baixo) replay só checava `.Violated` — agora `shrink.replays > 0`, witness
`Tape`, replay do token `bt1_` e `seen == 10u64` (mínimo do shrinkage do
`uint_span(0,100)`). Sem achado aberto.

## Revisão de engenharia

Revisão em subagente separado no mesmo diff: `RE-1` (`name :` com espaço e
comentário `//` entre campos escapavam do script) corrigido com
`strip_comments` (respeita strings) e regex `name[[:space:]]*:`; `RE-2`
(`test_dep` verify com `.Path`/`.Git` falso passava) corrigido exigindo
`source: .Blood` oficial; `RE-3` (comentário com `]` em `test_deps` dava
falso positivo) corrigido pelo `strip_comments`; `RE-4` (propriedades não
falsificavam sinal/expoente/arredondamento) corrigido pelo esperado manual e
gerador amplo — mutações `m3/m4/m5` agora derrubam `decimal_round_trip`;
`RE-5` (shrink tautológico) corrigido com `seen == 10`. A-1 da auditoria
(colchetes aninhados em `test_deps`) corrigido com `manifest_bracket`
(scaner de strings/colchetes balanceados) e 2 casos novos no selftest.
Sem achado aberto; custo da suíte permanece ~1 s.

## Code audit

Auditoria em subagente separado no diff: C-1..C-6 conferidas (92 testes,
92/92 sem cache, selftest passou de 17→19 após A-1, lock/hash oficiais,
versões e docs coerentes). `A-1` (alto): `test_deps` com colchetes aninhados
(`caps: []`) furava o regex e aceitava `calc.eval` como test_dep; corrigido
com `manifest_bracket` e casos `test_dep_nested_brackets` (vermelho) e
`test_deps_nested_brackets_green` (verde) no selftest. `A-2` (gate):
este arquivo no índice + `make gate` verde antes do commit. `A-3` (replay):
`seen == 10u64` verifica o witness encolhido mínimo; mutações de shrink/replay
não executadas por hash pinado do pacote oficial — declarado. `A-4` (tempos):
coverage registra condição e medição sem cache (~1,1 s). Mutações auditadas
(`sqrt`, `lexer`, `arith`, `factorial`) e `m1..m5` derrubaram a suíte na
asserção; docs/coverage com 92 testes, 6+1 properties e Fatia 9.

## Pendências

- `blood bench`/`@budget` (Fase de desempenho) segue planejado; `pkg/verify`
  agora cobre property/shrinking/replay (não model/compare/liveness, que a
  checklist não pede).
- Variáveis com atribuição (`x = ...`) e constantes/funções restantes da v1
  (ADR-0003) continuam para as próximas fatias.
- Dívidas anteriores: `BF-1` (`pkg/ui` nativo), `BF-2` (`umask` global),
  `RE-2/RE-3/RE-4` da Fatia 7, `MemFs`/fuzz/CI remoto.
