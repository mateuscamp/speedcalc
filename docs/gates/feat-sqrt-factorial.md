# Gate de entrega — feat/sqrt-factorial

## Vermelho

TDD: com stubs `Decimal.sqrt`/`Decimal.factorial` devolvendo zero, falharam
por asserção (não por compilação): `oracle: sqrt matches decimal oracle`
(`decimal_tests.blood:330`), `oracle: factorial matches decimal oracle`
(`:347`), `sqrt rejects negative with Domain` (`:359`), `factorial rejects
domain and overflow` (`:368`), `evaluates sqrt and factorial builtins`
(`eval_tests.blood:36`) e `function errors are typed` (`:44`). Na base `main`
os testes novos não compilam (`MAX_FACTORIAL`/`sqrt`/`factorial`/`Error.Domain`
ausentes). Depois do código final, mutações em cópia descartável
`/tmp/opencode/mut-final8` (todas em asserção): `m1` `sqrt` sem iterações
(`while i < 0`) derruba `sqrt_tests.blood:12` e `:45`; `m2` `factorial` sem
`round_prec` derruba `factorial_tests.blood:12`; `m3` `sqrt` aceitando
negativo derruba `sqrt_tests.blood:25`; `m4` orçamento de chamadas removido
derruba `eval_tests.blood:56`; `m5` nome de função não validado derruba
`eval_tests.blood:51`.

## Erro deliberado

Erro deliberado do ciclo: stub de `factorial` sem arredondamento final fez
`factorial_tests.blood:12` falhar por asserção contra o oráculo; restaurado
verde. As mutações `m1..m5` acima confirmam cada correção. Fitness functions:
`make check-selftest` → `SELFTEST ok: 12 casos (1 verde + 11 violacoes
reprovadas)`.

## make check

Snapshot final: `nix develop -c make check` verde — `blood check` ok;
`blood test`: 85/85 (`picked=85 passed=85`, number 29 = decimal 23 + sqrt 4 +
factorial 2, expr 9, eval 12, session 17, ui 18); `blood lint` 0 achados;
`tools/check_architecture.sh` ok. `BLOOD_NO_VERDICT_CACHE=1 blood test`:
`executed=85 passed=85 failed=0`. `make check-selftest`: 12 casos; `make
secrets` ok. Tempos medidos após 1 linha de comentário mudada: `blood check`
25 ms; `blood test` 439 ms. Oráculo: `uv run --no-project python
pkg/number/oracle/gen_vectors.py` reproduz `vectors.blood` (313 casos; 213
antigos preservados); Python 3.14.10 `decimal`, prec=50, ROUND_HALF_EVEN.

## Revisão de código

Revisão em subagente separado no diff: nenhum achado de correção. `RC-1`
(baixo, convenção) testes de `sqrt`/`factorial` movidos para
`sqrt_tests.blood` e `factorial_tests.blood`, irmãos dos módulos; `RC-2`
(baixo, lacuna) coberto com bordas `1e±100000`, entrada de 250 dígitos via
`parse_prec`, `sqrt()`/`factorial()` sem argumento (`Unsupported`) e fatorial
de inteiro gigante (`1e100000` → `Overflow`, `-1e100000` → `Domain`). Sondas
independentes do revisor: 1.153 `sqrt` extras e extremos ±100000 conferiram
com Python `decimal`; nenhum achado aberto.

## Revisão de engenharia

Revisão em subagente separado no mesmo diff: `RE-1` (médio, DoS) — 585
`sqrt(2)` em árvore balanceada dentro dos tetos de bytes/tokens gastavam
~4,15 s; corrigido com `MAX_EVAL_CALLS = 16` e `Error.TooManyCalls` (a 17ª
chamada falha antes de avaliar o argumento; teto de 16 chamadas de `sqrt`
cabe em ~113 ms pela medição de 7,1 ms/chamada do revisor), com teste de
orçamento e mensagem "muitas chamadas na expressão" na UI. `RE-2` (baixo,
lacunas) coberto pelos mesmos testes de borda do `RC-2`. Sem achados
corrigíveis restantes: overflow de expoente em `sqrt`/`factorial` e
`1e100000` validados; `AGENTS.md` atualizado com o teto de chamadas.

## Code audit

Auditoria em subagente separado no diff: C-1..C-6 confirmadas (85 testes finais
após as correções; 81 na auditoria inicial). `A-1` (docs): `decimal_tests.blood`
voltou a 23 testes com a movimentação para os arquivos irmãos e
`ui_tests.blood` atualizado para 18; Fatia 8 registra 85 testes, tempos e
`RE-1`. `A-2` (gate): este arquivo no índice e `make gate` verde antes do
commit. `A-3` (borda de `MAX_EXP` no oráculo): coberto por testes unitários
extremos (`1e±100000`, 250 dígitos) sem inflar o JSON do oráculo. `A-4`
(arquivos irmãos): atendido. Auditoria inicial confirmou oráculo reproduzível
(213 casos antigos intactos), 544 `sqrt` e 142 `factorial` extras batendo
string exata com Python `decimal`, e mutações `m1..m5` derrubando testes na
asserção. C-4 esclarecida: aninhamento profundo de chamadas é interceptado
pelo parser (`MAX_DEPTH=64`, `ParseError.NestingTooDeep`); `MAX_EVAL_DEPTH`
segue exercitado pela cadeia binária existente.

## Pendências

- `blood bench`/`@budget` para `sqrt`, `factorial` e aritmética continua
  planejado; o teto `MAX_EVAL_CALLS = 16` é o contorno de custo da fatia
  (revisitar com medição se `sqrt` ficar mais rápido ou se uma expressão
  legítima precisar de mais chamadas).
- `pkg/verify` (property/shrinking/replay) para invariantes de `Decimal` e
  parser segue planejado; o oráculo cobre os valores desta fatia.
- Variáveis com atribuição (`x = ...`) e constantes/funções restantes da v1
  (ADR-0003) seguem para as próximas fatias; `calc.eval.Environment` já existe.
- `BF-1` (`pkg/ui` nativo no NixOS), `BF-2` (`umask` global), `RE-2/RE-3/RE-4`
  da Fatia 7 e `MemFs`/fuzz/CI remoto seguem como dívidas declaradas.
