# Gate de entrega — chore/linguist-attributes

## Vermelho

Não há teste de código novo: a mudança é só configuração de atributos Git para
o Linguist. Verificação escolhida, executada na base `28feacf`:
`git check-attr linguist-vendored linguist-generated -- tools/check_architecture.sh .githooks/pre-commit pkg/number/oracle/gen_vectors.py`
respondeu `unspecified` para os três caminhos (as linguagens de `tools/` e
`pkg/number/oracle/` dominavam a barra do GitHub). No worktree com a mudança,
`git check-attr -a` mostra `linguist-vendored: set` em
`tools/check_architecture.sh`, `.githooks/pre-commit`,
`pkg/number/oracle/gen_vectors.py` e `pkg/number/oracle/vectors.blood`;
`pkg/expr/parser.blood` e `Makefile` seguem sem atributo Linguist.

## Erro deliberado

Em cópia descartável (`/tmp/opencode/attr-delib`) com o mesmo `.gitattributes`,
trocar `/tools/**` por `/tool/**` fez
`git check-attr linguist-vendored -- tools/check_architecture.sh` voltar a
`unspecified` (o `.githooks` continuou `set`). Padrão correto restaura `set`.

## make check

`nix develop -c make check` verde: `blood check` → `ok: check`; `blood test` →
`ok listed=0 picked=38 executed=38 passed=38 failed=0 skipped=0 refused=0`;
`blood lint` → `ok: 0 lint findings`; `tools/check_architecture.sh` sem saída
(ok). `make check-selftest` → `SELFTEST ok: 12 casos (1 verde + 11 violacoes
reprovadas)`. `make gate` verde antes do commit.

## Revisão de código

Revisão em subagente separado (somente leitura) no diff: nenhum achado de
correção; sintaxe de `.gitattributes` válida, padrões casando os caminhos-alvo,
nenhum `.blood` do produto ou `Makefile` escondido, `git diff --check` limpo.

## Revisão de engenharia

Achado `RE-1` (baixo, corrigido): `gen_vectors.py` é fonte mantido à mão, não
saída gerada, então `linguist-generated` não era semanticamente correto.
Corrigido marcando `/pkg/number/oracle/**` como `linguist-vendored` (cobre o
gerador e `vectors.blood`, ambos fora do produto). Sem achados restantes.

## Code audit

Auditoria em subagente separado sobre o diff: alegações da evidência conferidas
com `git check-attr` na base e no worktree, sem discrepância; o erro deliberado
(`/tool/**`) se comporta como descrito. Ressalva de processo (marcadores
provisórios na evidência) corrigida antes do commit. Vermelho de código não se
aplica (mudança só de atributos Git); a verificação que falhava antes era o
`check-attr` `unspecified`.

## Pendências

Nenhuma `RC-N`/`RE-N`/`BF-N` aberta por esta fatia. O `.blood` ainda não aparece
na barra do GitHub até `github-linguist/linguist#8427` (ou equivalente) ser
mesclado; este PR só tira ferramentas/oráculo da contagem.
