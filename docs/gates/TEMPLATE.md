# Gate de entrega — <branch>

> Copie para `docs/gates/<branch-com-barras-trocadas-por-hifen>.md`, `git add`
> o arquivo e preencha cada seção antes de `make gate`. O hook `pre-commit` e o
> `pre-push` rodam `tools/gate.sh` e bloqueiam sem este arquivo no índice.
> Não deixe `PREENCHER`, `TODO`, `TBD` ou `{{...}}`: o gate reprova.

## Vermelho

<Teste novo/de regressão visto falhando na asserção antes do código: comando e
linha da falha. Se for só docs/script, diga qual verificação falhou antes.>

## Erro deliberado

<Qual erro plausível foi plantado, qual teste/checagem reprovou e que voltou ao
verde depois. Para fitness functions, cite `make check-selftest`.>

## make check

<Saída resumida de `make check` e `make check-selftest` neste snapshot.>

## Revisão de código

<Achados `RC-N` da `revisao-de-codigo` em contexto separado (ou "nenhum achado
de alto sinal encontrado"). Liste os abertos.>

## Revisão de engenharia

<Achados `RE-N` da `revisao-engenharia` em contexto separado (ou "nenhum achado
relevante"). Liste os abertos.>

## Code audit

<Resultado da `code-audit` (alegações conferidas, comandos, vermelho em cópia
descartável) ou "não executado; PR fica draft" declarado.>

## Pendências

<Itens abertos ligados a `RC-N`/`RE-N`/`BF-N` e o próximo passo.>
