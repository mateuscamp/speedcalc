# speedcalc

Calculadora científica de alta precisão (decimal, 50 dígitos) baseada no
SpeedCrunch, escrita em [Blood](https://blood-lang.org/) 0.0.26.

> **Status:** experimento em andamento (pacotes em 0.x), **paralisado por
> enquanto** aguardando maior maturidade da linguagem; sem compatibilidade
> garantida. O objetivo é testar a linguagem Blood usando a calculadora como
> carga real — não é paridade de produto com o SpeedCrunch (ADR-0003).

## Retomada

Gatilhos para retomar as implementações:

- o Blood reconhecer headers do Nix store — [anomalyco/blood#1775](https://github.com/anomalyco/blood/issues/1775) e [anomalyco/blood#4675](https://github.com/anomalyco/blood/pull/4675);
- o `pkg/ui` aceitar `wgpu-native`/wrapper `BLOOD_CC` fora dos roots de sistema no Linux — [anomalyco/blood#5959](https://github.com/anomalyco/blood/issues/5959);
- ou atualizar a toolchain pinada (exige ADR novo).

Abertos os gatilhos, a ordem é: `BF-1` (`docs/blood-findings.md`), variáveis
com atribuição e constantes/funções restantes da v1, e as pendências locais
(`RE-2`/`RE-3`/`RE-4` da Fatia 7, `MemFs`/fuzz, `BF-3`). `BF-2` fica fora
desses gatilhos: só destrava se a toolchain nova expuser `umask` público (ou
com uma issue própria a abrir).

## O que já funciona

- `calc.number` — `Decimal` em Blood puro (dígitos base 10, `Vec<u8>`), parse,
  formatação, arredondamento half-even a 50 dígitos, `+ - * / %`, resto exato,
  `sqrt` por Newton com guarda e fatorial inteiro limitado (0..1000), comparado
  contra 313 vetores de oráculo (Python 3.14.10 `decimal`).
- `calc.expr` — lexer + parser descendente recursivo (precedência, parênteses,
  unário, `^` à direita, identificadores e chamadas) com erro tipado e posição.
- `calc.eval` — avaliador sobre `Environment`, `+ - * / % ^`, variáveis,
  funções `sqrt`/`factorial` e erro tipado (`DivByZero`, `UnknownVariable`,
  `ExponentNotInteger`, `Domain`, etc.).
- `calc.session` — `Session`/`HistoryEntry` em JSON, gravação atômica `0600`
  em diretório `0700`, leitura com teto de 1 MiB e recusa de arquivo/pai
  frouxo ou symlink.
- `calc.ui` — TUI em `pkg/tui` (entrada, histórico, Enter avalia), teste
  funcional headless em `tui.TestApp`, histórico restaurado/gravado via
  `calc.session` (XDG; BF-2 sem `umask` global).

## Comandos

```sh
nix develop          # ou `direnv allow`: Blood 0.0.26, clang, lld
make hooks           # ativa .githooks (pre-commit/pre-push)
make check           # blood check + blood test + blood lint + arquitetura
make check-selftest  # falsifica as fitness functions em cópia descartável
make gate            # portão obrigatório antes de commit/push/PR
make bench           # benchmarks bench_* de calc.number (+ add mul div sqrt factorial)
blood run calc.ui.main
```

Antes de commit/push/PR, preencha `docs/gates/<branch>.md` a partir de
`docs/gates/TEMPLATE.md`; o `make gate` e os hooks bloqueiam sem ele.

O oráculo de `calc.number` é regenerado fora do produto:

```sh
uv run --no-project python pkg/number/oracle/gen_vectors.py \
  > pkg/number/oracle/vectors.blood
```

## Estrutura

- `pkg/number/` (`calc.number`), `pkg/expr/` (`calc.expr`), `pkg/eval/` (`calc.eval`), `pkg/session/` (`calc.session`), `pkg/ui/` (`calc.ui`)
- `docs/adr/` — decisões (0001 arquitetura de pacotes, 0002 motor decimal próprio, 0003 experimento Blood)
- `docs/gates/` — template e evidência obrigatória de gate por branch
- `docs/blood-coverage.md` — checklist de recursos do Blood exercitados
- `docs/blood-findings.md` — diário de atrito da linguagem (BF-N)
- `tools/check_architecture.sh` — fitness functions de fronteira, caps, FFI e legibilidade
- `tools/check_selftest.sh` — falsificação das fitness functions
- `tools/gate.sh` + `.githooks/` — gate de entrega (evidência, segredos, check, selftest)
- `AGENTS.md` — contrato do agente (comandos, fronteiras, TDD, segurança, versionamento)

## Licença

GPL-3.0-or-later (`LICENSE`). Constantes/funções/unidades futuras vindas do
SpeedCrunch (GPL-2.0-or-later) guardam origem e commit.
