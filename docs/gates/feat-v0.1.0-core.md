# Gate de entrega — feat/v0.1.0-core

## Vermelho

Na base `4f66f60`, em cópia descartável (`/tmp/opencode/audit-base` +
`audit_base_tests.blood`): 5 testes de regressão falharam por asserção —
`RC-1` `(1e100000)^100000` não retornava erro;
`RC-2` parse de `"1"+100001 zeros` aceitava expoente > `MAX_EXP`;
`RC-3` parser aceitava 8193 bytes/70 parênteses; `RC-3` eval aceitava 300
adições; `RE-2` `to_str` de `1e100000` retornava 100001 chars.
Mutações em cópia descartável do head: remover a guarda de
`integer_abs_bounded` derruba o teste `RE-1` (trap `integer_overflow`); remover
`ensure_exp` de `div`/`rem` derruba o teste `RE-2`; remover o clamp de
`MAX_DIGITS` derruba `parse_prec clamps precision to MAX_DIGITS (A-2)`;
remover `enter/leave` de chamada e `^` derruba `parser depth limit covers calls
and power chains (A-2)`; trocar a mensagem de `DepthExceeded` derruba o FT
`deep expression shows depth error (A-2)`. O gate sem evidência no índice saiu
1 (`GATE: falta docs/gates/feat-v0.1.0-core.md no indice`).

## Erro deliberado

`tools/check_selftest.sh` falsifica `check_architecture.sh` em 11 violações
(dependência proibida, `ffi` em número, `c_sources` no `ui`, `allow_ffi` fora
da cadeia, `.Net`, `caps` não vazio, nome proibido em `priv`, arquivo >500,
função >40, `extern service`) + baseline; `SELFTEST ok: 12 casos`. Erros
deliberados anteriores (empate half-even, associatividade de `^`, sinal de `%`,
`Submit` da UI) continuam cobertos pela suíte.

## make check

Snapshot final: `make check` verde — `blood check ok`; 38 testes
(`picked=38 passed=38 failed=0`); `blood lint` 0 achados;
`tools/check_architecture.sh` ok. `make check-selftest` →
`SELFTEST ok: 12 casos`. `make secrets` ok. Tempos medidos (1 linha de
comentário mudada): `blood check` 40 ms; `blood test` 344 ms.

## Revisão de código

`revisao-de-codigo` em contexto separado no diff `4f66f60..árvore` (snapshot
`ee3c00af...` antes dos ajustes A-1/A-2): 1 achado de regra `RC-1` — campos
`priv` em `Decimal` usados sem linha em `docs/blood-coverage.md` — corrigido
com a linha na checklist. Nenhum bug de correção de alto sinal nos demais
pontos (limites de expoente, profundidade, `to_str`, acessores, chamadores).

## Revisão de engenharia

`revisao-engenharia` em contexto separado no mesmo diff: veredito **Aprovar**.
`RE-1` (`integer_abs_bounded` podia estourar `i64` perto de `i64::MAX`) e
`RE-2` (overflow de expoente em `div`/`rem` sem teste) corrigidos com teste de
fronteira e mutação. `RE-3` (alinhamento O(gap) em `add`/`rem`, ≤200k dígitos,
limitado por `MAX_EXP` e `MAX_EVAL_DEPTH`) segue como dívida declarada, não
bloqueador do caminho atual.

## Code audit

`code-audit` em contexto separado (modo auditar, read-only) sobre o diff
`4f66f60..árvore`: conclusão **sem bloqueadores observados no escopo
verificado**; alegações C-1..C-14 confirmadas (limites, `ensure_exp`, campos
privados, acessores, `MAX_EXP` único, vermelho na base, mutações RE-1/RE-2,
selftest, RE-3 como dívida). Achados de processo/tests: `A-1` contagem/tempos
em `docs/blood-coverage.md` (corrigido: 23→35→38 testes, tempos 40 ms/344 ms,
`decimal_tests` 17), `A-2` lacunas de teste de `MAX_DIGITS`/profundidade em
chamada e `^`/mensagem `DepthExceeded` (3 testes adicionados e verificados por
mutação), `A-3` esta evidência (atualizada). Também corrigido o alvo
`make check-selftest` que faltava no `Makefile`. Vermelho na base: 5 testes
falharam na asserção; CI do GitHub não foi executada neste ambiente.

## Pendências

- `RE-3`: reduzir/limitar o custo O(gap) de alinhamento em `add`/`rem` (tarefa
  própria com bench; hoje limitado por `MAX_EXP`/`MAX_EVAL_DEPTH`).
- `calc.session` (persistência JSON, permissões 0600/0700) segue fora deste PR
  (WIP em `/tmp/opencode/wip_session`).
- Janela nativa `pkg/ui` bloqueada por BF-1 no NixOS; v1 usa `pkg/tui`.
- `blood run calc.ui.main` (fumaça manual de terminal) e CI do GitHub não
  executados; PR #1 permanece draft até revisão humana.
