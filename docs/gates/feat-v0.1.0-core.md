# Gate de entrega — feat/v0.1.0-core

## Vermelho

Nesta entrega (gate de governança) o vermelho é o próprio `tools/check_architecture.sh`
antigo aceitando violações: na revisão `RC-4` (dependência em `calc.number`/`calc.expr`),
`RC-5` (`ffi: Ffi {}` em manifesto) e `RC-6` (nome proibido em `priv`), verificado em
cópia descartável pelos revisores. `tools/check_selftest.sh` agora injeta essas e mais
8 violações e exige exit != 0 em cada uma; o script corrigido reprova todas (baseline
verde). As fatias anteriores (Decimal, parser, eval, TUI) registraram os vermelhos no
histórico e em docs/blood-coverage.md (stub -> asserção falhando -> verde).

## Erro deliberado

O `check_selftest.sh` é a falsificação permanente das fitness functions: cada caso
altera uma cópia descartável e exige que `tools/check_architecture.sh` saia diferente
de zero (11 violações + baseline). Se alguém enfraquecer o script, o selftest quebra.

## make check

`make check` verde: blood check ok; 23 testes passando; blood lint 0 achados;
`tools/check_architecture.sh` ok. `make check-selftest` novo: 12 casos ok.

## Revisão de código

`revisao-de-codigo` em contexto separado sobre o snapshot: RC-1 (limite de expoente
não aplicado em mul/power/to_str), RC-2 (parse passa de MAX_EXP após normalize/round),
RC-3 (sem teto de bytes/tokens/profundidade), RC-4 (dep proibida aceita pelo script),
RC-5 (ffi em manifesto aceito), RC-6 (nomes proibidos só em pub e uso de `base`).
Nesta entrega: RC-4/RC-5/RC-6 (script) corrigidos com selftest; RC-6 (uso de `base` no
código) renomeado. RC-1/RC-2/RC-3 seguem abertos.

## Revisão de engenharia

`revisao-engenharia` em contexto separado: RE-1 (sem tetos de entrada), RE-2 (expoente
e to_str sem verificação), RE-3 (alinhamento O(gap) em add/rem), RE-4 (script aceitava
dependência proibida/FFI; corrigido aqui com selftest), RE-5 (MAX_EXP duplicado),
RE-6 (campos de Decimal públicos), RE-7 (testes de limites/erro). RE-1/RE-2/RE-3/
RE-5/RE-6/RE-7 seguem abertos.

## Code audit

Não executado ainda para o diff acumulado do PR #1. Enquanto não rodar, o PR #1
permanece draft e os achados RC/RE acima ficam listados como pendências.

## Pendências

- Corrigir RC-1/RC-2/RE-2 (teto de expoente em parse pós-normalize e em toda aritmética;
  `to_str` com teto) com teste de regressão.
- Corrigir RC-3/RE-1 (MAX_INPUT_BYTES, MAX_TOKENS, MAX_DEPTH no parser/avaliador).
- Corrigir RE-3 (alinhamento de expoentes), RE-5 (constante única), RE-6 (encapsular
  Decimal), RE-7 (testes de borda e erro na UI).
- Rodar `code-audit` do diff e emendar este arquivo/PR.
- `pkg/session` (WIP em /tmp/opencode/wip_session) fora deste PR.
