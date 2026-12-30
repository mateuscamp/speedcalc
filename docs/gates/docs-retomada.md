# Gate de entrega — docs/retomada

## Vermelho

Mudança só de documentação (`README.md`), sem teste de código novo. Verificação
escolhida na base `main`: `git show main:README.md | grep -c '^## Retomada'`
respondeu `0`; no worktree com a seção, `grep -q` de `## Retomada` e dos links
`issues/1775`, `pull/4675` e `issues/5959` passa (`README_OK`). Em cópia
descartável `/tmp/opencode/README.mut` trocando `issues/1775` por
`issues/999999`, o mesmo `grep -q` falhou (`MUT_FAIL`).

## Erro deliberado

Erro deliberado em cópia descartável: mutar o link `#1775` no README fez a
checagem de links (`grep -q 'issues/1775'`) reprovar; restaurado, verde.
Este arquivo de evidência também é exigido pelo gate (`make gate` sem ele
reprova com `GATE: falta docs/gates/docs-retomada.md no indice`).

## make check

`nix develop -c make check` inalterado e verde (README não entra no build):
`blood check` ok; 95 testes; `blood lint` 0 achados;
`tools/check_architecture.sh` ok. `make check-selftest` →
`SELFTEST ok: 19 casos (3 verdes + 16 violacoes reprovadas)`; `make secrets`
ok. `make gate` verde antes do commit.

## Revisão de código

Revisão em subagente separado no diff docs-only (`README.md`): `RC-1` (baixa)
`BF-2` aparecia entre os passos destravados pelos gatilhos, mas nenhum deles o
resolve (`umask` público depende de API nova); corrigido no README,
qualificando `BF-2` como fora dos gatilhos (só destrava se a toolchain nova
expuser `umask` público ou issue própria). Sem outros achados de correção.

## Revisão de engenharia

Mesma revisão em contexto separado: `RE-1` (baixa) o resumo de `#5959` como
"`pkg/ui` não depender de caminhos FHS" era mais amplo que a issue (que trata
do wrapper `BLOOD_CC`/`wgpu-native` rejeitado fora dos roots de sistema no
Linux); texto ajustado. Sem impacto de runtime, segurança, dependências ou
build; nenhum outro achado relevante.

## Code audit

Auditoria em contexto separado do diff docs-only: `A-1` (baixa) esta evidência
já estava preenchida como "sem achados" antes da revisão; corrigida com o
registro de `RC-1`/`RE-1`. Links `anomalyco/blood#1775` (issue aberta),
`#4675` (PR aberto, `Closes #1775`) e `#5959` (issue aberta) conferidos via
`gh`; `make check`/`make gate` verdes; nenhum arquivo de código alterado; o
vermelho de código não se aplica (diff sem código) e a checagem de conteúdo do
README foi vista falhar na base/mutação.

## Pendências

Projeto paralisado aguardando maturidade da linguagem: gatilhos de retomada são
`anomalyco/blood#1775` + `#4675` (headers do Nix store), `#5959`
(`pkg/ui`/`BLOOD_CC` com `wgpu-native` fora dos roots de sistema) ou
atualização da toolchain pinada com ADR novo; depois `BF-1`, variáveis/
constantes da v1 e pendências locais (`RE-2`/`RE-3`/`RE-4` da Fatia 7,
`MemFs`/fuzz, `BF-3`). `BF-2` fica fora desses gatilhos (só destrava se a
toolchain nova expuser `umask` público ou issue própria). Sem outras
pendências para este encerramento.
