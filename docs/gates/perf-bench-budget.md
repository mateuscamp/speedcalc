# Gate de entrega — perf/bench-budget

## Vermelho

Fatia de benchmarks/contadores: os 3 testes de `bench_tests.blood` passaram de
primeira sobre o código existente (lacuna de TDD registrada: são caracterização
de `@budget`/contadores, não código de produto novo no núcleo). Mutação em
cópia descartável `/tmp/opencode/mut-final10`: trocar
`digits_len_without_alloc` para `d.to_str().len()` (alocação sob
`@budget(max_heap_allocs: 0, max_buffer_copies: 0)`) fez
`budget allows zero-alloc accessor` falhar com
`blood trap: heap_budget_exceeded in std.push_byte_slow at std/bytes.blood:878`
(exit 1). Em `/tmp/opencode/mut-final10b`, mutar `bench_sqrt` para
`bench_parse("x")` fez `blood bench -k bench_sqrt` falhar com
`calc.number.bench_sqrt exited with status 101: blood trap: assertion_failed
in calc.number.bench_parse` (sem fallback `??` desde a revisão). Trocar
`while b.step()` por `while false` em `bench_add` fez `blood bench -k
bench_add` sair 0 com `0.00 0.00` — registrado como BF-3 (risco aceito, não é
falha de teste). A versão inicial com `??` foi achada pela revisão e trocada
por `assert` antes do commit.

## Erro deliberado

Erro deliberado em cópia descartável: mutação de alocação no acessor sob
orçamento zero derruba `budget allows zero-alloc accessor` com trap
`heap_budget_exceeded`; restaurada, verde. Mutação de entrada inválida em
`bench_parse` aborta o benchmark com status 101 (não mascara erro). BF-3:
loop vazio em `bench_add` reporta 0.00 ns e exit 0; documentado em
`docs/blood-findings.md` como risco aceito sem fitness function automática.
Fitness functions: `make check-selftest` →
`SELFTEST ok: 19 casos (3 verdes + 16 violacoes reprovadas)`.

## make check

Snapshot final: `nix develop -c make check` verde — `blood check` ok; 95
testes (`number 38 = 35 + 3`, `expr 10`, `eval 12`, `session 17`, `ui 18`);
`blood lint` 0 achados; `tools/check_architecture.sh` ok. `make
check-selftest`: 19 casos; `make secrets` ok. `make bench` (manual, não é
gate): descobre 5 benchmarks `calc.number.bench_add/mul/div/sqrt/factorial`,
todos com mediana > 0 — execução final ~69 ns add, ~314 ns mul, ~7,67 µs div,
~7,28 µs factorial, ~1,06 ms sqrt por iteração; ~1,8 s total (-O3; 3 warmups,
15 samples, batch ~5 ms). Referência da auditoria: 67,6–68,8 ns add,
308–316 ns mul, 7,66–7,77 µs div, 7,27–7,35 µs factorial, 1,06–1,08 ms sqrt.
Tempos: `blood check` 20 ms; `blood test` 451 ms com cache quente (~1,1 s sem
cache), medidos após mudança em `bench.blood`.

## Revisão de código

Revisão em subagente separado no diff: `RC-1` (médio) `??` mascarava parse e
falha de operação dentro do benchmark — corrigido com `bench_parse`/`match
try ... assert false` em todos os cinco benches (entrada inválida agora aborta
101; probe com `div(0)` deixou de medir `clone` barato); `RC-2` (médio/baixo)
contadores incluíam `parse` e `>=` tautológico — corrigido: parse antes dos
snapshots, mede só `mul`, exige `heap_allocs`/`heap_bytes`/`buffer_copies`
estritamente `>`; `RC-3` (baixo) orçamento frouxo — apertado de
100000/1000000 para 32 allocs/8 copies (baseline 14/3, ~2× folga) e
caracterização documentada; `RC-4` (baixo) docs de inputs/sampling — corrigido
(29+29, 25/25, 29+29=58; 3 warmups/15 samples/batch ~5 ms; custo end-to-end).
Sem achado aberto.

## Revisão de engenharia

Revisão em subagente separado: `RE-1` (médio) budgets frouxos e `>=`
tautológico — corrigido junto com `RC-2/RC-3` (32/8, `>` estrito, parse fora
dos snapshots, nota de caracterização); `RE-2` (baixo) medição end-to-end com
alocação por iteração e `??` mascarando regressão — `??` removido (RC-1) e
custo end-to-end explicitado em `docs/blood-coverage.md` (dígitos/entradas
corrigidos); `RE-3` (baixo) BF-3 sem fitness function automática — mantido
`make bench` manual (benchmark de tempo ruidoso em CI) e registrado
explicitamente como **risco aceito** em `docs/blood-findings.md` (BF-3).
Sem achado corrigível restante.

## Code audit

Auditoria em subagente separado: C-1..C-6 confirmadas (95 testes, selftest 19,
5 benches com mediana > 0 em 2 execuções, budget trap `heap_budget_exceeded`,
BF-3 reproduzido, docs/versão coerentes). `A-1` (baixo): `copies_after >=`
passava mesmo sem cópia — corrigido para `>` (e isolado em `mul`), verificado
verde; `A-2` (baixo, docs): textos diziam que medianas foram conferidas "no
gate", mas `make gate` não roda `make bench` — corrigido para conferência
manual registrada nesta evidência; `A-3`/C-6: gate criado com 7 seções,
arquivos no índice, `make gate` verde antes do commit. Mutação de `bench_parse`
inválido aborta com trap; `??` eliminado; BF-3 mantido como risco aceito.

## Pendências

- `BF-3`: `blood bench` não falha com benchmark sem iterações (0.00 ns, exit
  0); sem fitness function automática — risco aceito e conferência manual em
  cada entrega com `make bench`.
- `RE-2`/`RC-2` caracterização: o teste de contadores exige alloc/cópia > 0 em
  `mul`; se uma otimização futura zerar alocações, ajustar teste e baseline.
- Benchmarks medem custo end-to-end (com alocação do resultado); otimização
  de caminho quente/contadores de pico fica para uma fatia própria se pedida.
- Dívidas anteriores: variáveis com atribuição (`x = ...`) e constantes/
  funções restantes da v1; `BF-1`, `BF-2`, `RE-2/RE-3/RE-4` da Fatia 7,
  `MemFs`/fuzz/CI remoto.
