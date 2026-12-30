# 0002 — Motor decimal e transcendentais próprios em Blood

**Status:** Proposto
**Data:** 2026-12-30
**Driver ★:** cobertura de recursos da linguagem Blood (ADR-0003); a correção
decimal em 50 dígitos é a amostra

## Contexto

Uma calculadora "baseada no SpeedCrunch" deve entregar o que faz o SpeedCrunch
ser o SpeedCrunch: aritmética **decimal** de alta precisão (50 dígitos por
padrão, sem o `0.1 + 0.2 = 0.30000000000000004` do binário) e funções
transcendentais confiáveis na mesma precisão.

O objetivo do experimento é exercitar a própria linguagem (ADR-0003), então
adotar C via FFI testaria o FFI, não o Blood: o motor numérico é a amostra
escolhida para exercitar tipos, ownership, generics, `Vec`/`std.bigint`,
efeitos e testes de propriedade.

O Blood 0.0.26 (verificado com `blood guide std` e `blood map --sig std`) tem
`f64` (15–17 dígitos, binário), `std.f64.*` só nessa precisão, e
`std.bigint.BigInt` com `MAX_LIMBS` fixo e sem decimal flutuante nem
transcendentais. Os pacotes oficiais `decimal`, `rational` e `uint` são
*early* e cobrem dinheiro, frações e larguras de bits, não ponto flutuante
decimal com séries.

O SpeedCrunch resolve isso com `src/math/floatnum`, um decimal flutuante em C
(~12,6 mil linhas com o `bc_num`; 50 dígitos padrão, `MAXDIGITS = 250`,
famílias de `exp`, `ln`, trigonometria, gama e `erf`). A primeira versão deste
plano (motor dele via FFI atrás de ACL) foi recusada pelo usuário com a
pergunta "por que não Blood puro?". A licença não é empecilho: o usuário
aceitou GPL-3.0-or-later. O que fica em jogo é se a calculadora é escrita
toda em Blood — inclusive o motor numérico, que é o que o projeto existe para
exercitar — ao custo de assumir a correção do cálculo.

## Alternativas consideradas

| Opção | Ganha | Perde | Driver afetado | Viável? |
|---|---|---|---|---|
| A. Motor decimal e transcendentais próprios em Blood (**escolhida**) | projeto 100% Blood, sem FFI/C no workspace, WASM aberto, licença livre (GPL-3.0-or-later por escolha), estado de erro e memória sob as regras de tipos do Blood | nós provamos a correção; mais tempo até a primeira versão útil; transcendentais (gama, `erf`) ficam para fases finais; precisa de oráculo externo de teste | ★ correção decimal; viabilidade | sim, em fases |
| B. `floatnum` do SpeedCrunch (C, GPL-2.0-or-later) via FFI atrás de `calc.number` | semântica decimal, famílias de funções e suíte C prontas; entrega o ★ cedo | o núcleo mais interessante fica em C; build C; FFI é pré-alpha no Blood 0.0.26; estado global de erro do C entre chamadas | ★; identidade "em Blood" | sim, mas recusada |
| C. MPFR/GMP via FFI | manutenção ativa; arredondamento correto | base binária: reproduzir a semântica decimal exige camada decimal própria por cima; C no núcleo | ★ | custo maior e menos fiel |
| D. `f64` do std | trivial | 15–17 dígitos binários: deixa de ser SpeedCrunch | ★ | não |
| E. Pacotes `decimal`/`rational`/`uint` | nativos | escopo dinheiro/fração/bits; *early*; sem transcendentais a 50 dígitos | ★ | não hoje |

## Decisão

O motor numérico é código Blood em `pkg/number` (`calc.number`), sem C e sem
FFI no workspace. O único C/FFI do projeto é o que o `pkg/ui` já traz por
baixo, dentro das dependências oficiais.

- Tipo `Decimal` representando `(-1)^sinal × coeff × 10^exp` com coeff em
  base 10 (ou 10⁹) em `Vec` próprio; precisão corrente é contexto explícito,
  padrão 50 dígitos significativos mais dígitos de guarda para operações
  internas (o número exato de guarda é decisão de implementação testada).
- Aritmética `+ - * /`, potência inteira, comparar, fazer zero/NaN/Infinity
  com as mesmas convenções de exibição do SpeedCrunch; arredondamento no
  último dígito significativo (half-even) ao fim de cada operação pública.
- `sqrt` por Newton sobe inteiro exato; `exp`/`ln`/`pow`, trigonometria,
  hiperbólicas e depois gama/`erf` entram em fases, todas sobre a mesma
  infraestrutura de redução de argumento e séries em `calc.number`.
- **Contrato de erro:** N dígitos significativos com erro ≤ 1 ulp no último
  dígito, usando guarda, verificado contra oráculo e propriedades. Não é a
  promessa de arredondamento correto do MPFR; se um caso difícil de arredondar
  aparecer, é bug com vetor de regressão, não promessa quebrada.
- **Oráculo de teste:** gerador fora do produto (Python `decimal`/`mpmath` ou o
  SpeedCrunch instalado), com versão pinada; vetores e script gerador ficam no
  repositório com procedência. O produto não depende do oráculo em tempo de
  execução nem de build.
- **Licença:** projeto sob **GPL-3.0-or-later** por escolha do usuário
  (`LICENSE` na raiz); dados copiados ou traduzidos do SpeedCrunch (constantes,
  funções, unidades — GPL-2.0-or-later) são compatíveis e guardam arquivo de
  origem e commit no commit que os introduz.

Fases de entrega (cada uma fecha com vetores e propriedades verdes; a v1 do
experimento corresponde à Fase 1 e as demais só entram quando a checklist de
`docs/blood-coverage.md` pedir, ADR-0003):

1. Fase 1 — `Decimal`: parse/formatar, `+ - * /`, arredondamento, `%`, potência
   inteira, `sqrt`, fatorial limitado. Já é uma calculadora útil.
2. Fase 2 — `exp`, `ln`, `log10`, `pow` real.
3. Fase 3 — trigonometria (`sin`, `cos`, `tan`, arcos) com modos de ângulo.
4. Fase 4 — hiperbólicas, gama, `erf`, `erfc` (paridade com o SpeedCrunch).

## Consequências

**Ganha:** a calculadora é Blood do parser à janela; sem build C/FFI no
workspace, sem estado global herdado e com o núcleo inteiro sob posse do
projeto (inclusive para WASM no futuro). O licenciamento GPL-3.0-or-later é
escolha, não obrigação de terceiro.

**Perde:** a correção de aritmética decimal e transcendentais vira trabalho
próprio, o mais difícil do projeto; a primeira versão útil demora mais que com
o `floatnum`; funções avançadas (gama, `erf`) chegam só nas últimas fases; é
preciso montar e manter o gerador de vetores e o contrato de guarda.

**Aceito conscientemente:** o contrato é erro ≤ 1 ulp no último dígito com
guarda, não arredondamento correto universal; performance de transcendentais
pode ficar atrás do C (orçamento de latência provisório de 50 ms por
avaliação típica). Gatilho para revisitar: se as fases 2–3 não fecharem o
contrato de erro ou o orçamento de tempo em duas iterações, volta ao usuário a
escolha de adotar um motor C (ADR novo), não uma troca silenciosa.

## Governança

| O que verifica | Mecanismo | Onde roda | Falha quando |
|---|---|---|---|
| Aritmética decimal a 50 dígitos | vetores de referência (`0.1+0.2=0.3`, arredondamento half-even, overflow de expoente, divisão, `sqrt`) e property tests (`pkg/verify`) em `calc.number` | `make check` e CI | qualquer vetor diverge da precisão/arredondamento declarado ou trap em entrada válida |
| Transcendentais | vetores por domínio (perto de 0, polos, argumentos grandes) contra oráculo pinado + identidades (ex.: `exp(ln(x)) = x`, `sin²+cos²=1`) | `make check` e CI | erro > 1 ulp no último dígito ou divergência de identidade fora da tolerância |
| Guarda e precisão | teste que varia o contexto de precisão (ex.: 20, 50, 100 dígitos) e confere o último dígito | `make check` | resultado depende de dígito de guarda insuficiente |
| Sem C/FFI no workspace | script de fronteira procura `allow_ffi`/`ffi`/`extern service` nos pacotes `calc.*` e símbolos externos no vendor | `make check` e CI | qualquer ocorrência em `pkg/number`, `pkg/expr`, `pkg/eval`, `pkg/session`; falha cita ADR-0002 |
| Procedência dos vetores | `pkg/number/oracle/` com script gerador, versão do oráculo e commit/versão do SpeedCrunch quando usado | revisão e CI | vetor sem gerador ou oráculo fora da versão pinada |
| Vazamento do tipo numérico | `calc.number` só exporta `pub` tipos/funções Blood; nenhum `extern` público | `blood map`/revisão | API pública expõe símbolo ou handle externo |

Regra derivada no `AGENTS.md`: "Todo o motor numérico é Blood puro; sem
FFI/C no workspace. Vetor novo entra com gerador e procedência."

## Notas

Autor: agente (OpenCode) · Criado em: 2026-12-30 · Aprovado em: —
Substitui: a versão anterior deste ADR (floatnum via FFI), ainda não aceita.
