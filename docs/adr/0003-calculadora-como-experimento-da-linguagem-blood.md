# 0003 — Calculadora como experimento de validação da linguagem Blood

**Status:** Proposto
**Data:** 2026-12-30
**Driver ★:** cobertura de recursos da linguagem Blood (com atrito registrado)

## Contexto

O objetivo declarado do projeto não é entregar um substituto do SpeedCrunch:
é **testar a linguagem Blood** usando uma calculadora como carga real. Isso
muda o critério de sucesso. Paridade de produto (390 constantes, unidades,
autocompletar, bitfield, abas, simbólico, gráficos) não mede nada sobre a
linguagem; o que mede é quantos recursos do Blood o código exercita em
situação de verdade, em quanto tempo o ciclo `blood check`/`blood test` fecha,
e o que quebra ou limita pelo caminho.

Blood 0.0.26 é pré-alpha: o atrito é esperado, e atrito não registrado vira
retrabalho e conclusão falsa ("a linguagem não dá conta" sem repro).

Quantum atual: continua um — um binário nativo desktop, dono dos arquivos
locais. O que muda é o escopo da amostra e o instrumento de medição.

## Alternativas consideradas

| Opção | Ganha | Perde | Driver afetado | Viável? |
|---|---|---|---|---|
| Clonar a paridade do SpeedCrunch | produto completo | meses gastos em matemática/tabelas que repetem o mesmo conjunto de recursos; pouco sinal novo sobre a linguagem | ★ cobertura; viabilidade | não |
| Fatia vertical + ampliação por recurso (**escolhida**) | cada fatia exercita um conjunto novo de recursos do Blood e termina testável de ponta a ponta | não é calculadora para uso diário tão cedo; para no meio de funções avançadas | ★ cobertura; ciclo de feedback | sim |
| Só micro-testes de recursos, sem app | rápido por recurso | não testa acoplamento real, UI, efeitos, performance nem construção de pacotes | ★ cobertura | não |

## Decisão

O projeto vira um experimento em fatias verticais, guiado por uma checklist de
recursos do Blood (`docs/blood-coverage.md`), com um diário de atrito
(`docs/blood-findings.md`).

Fatia v1 (uma calculadora mínima, de ponta a ponta):

- `calc.expr` + `calc.eval`: parsear e avaliar expressão de uma linha com
  `+ - * / ^ %`, parênteses, números decimais, variáveis (`x = ...`) e um
  conjunto pequeno de funções/constantes;
- `calc.number` em Blood puro (ADR-0002): `Decimal` de 50 dígitos com `+ - * /`,
  arredondamento half-even, `sqrt`, potência inteira e fatorial limitado;
  transcendentais e `exp`/`ln`/trig ficam para a fatia seguinte;
- `calc.session`: histórico em memória e persistência JSON com `Fs`/`caps`
  (testa `needs`/`provide`, `std.json`, permissões);
- `calc.ui`: interface TUI em `pkg/tui` — campo com `TextInputState`, lista de
  histórico e Enter — com teste funcional headless em `tui.TestApp`; a janela
  nativa `pkg/ui` fica adiada por BF-1 (`docs/blood-findings.md`: headers do
  clang em `/nix/store` fora dos roots de sistema do Blood 0.0.26);
- verificação: `pkg/verify` em invariantes do número e do parser; `blood bench`
  nas operações do `Decimal`; tempos de `blood check`/`blood test` medidos e
  registrados.

Fora da v1 e adiado sem cerimônia até a checklist pedir: unidades, catálogo
grande de constantes, autocompletar, docks, abas, bitfield, simbólico, plots,
gama/`erf`, WebAssembly, janela nativa `pkg/ui` (bloqueada por BF-1 no NixOS).
FFI/C fica **fora do experimento**: exercita integração C, não a linguagem.

Diferença consciente da v1 em relação ao SpeedCrunch: `%` é resto binário
(sinal do dividendo); o `%` percentual pós-fixo do SpeedCrunch e o operador
`mod` ficam para uma fatia própria.

Regras do experimento:

- Recurso novo do Blood só entra com: código de produção que o usa, teste que
  o cobre e linha marcada em `docs/blood-coverage.md`.
- Todo bug, limitação ou estranheza da linguagem achado no caminho vira
  entrada em `docs/blood-findings.md` (versão, repro mínimo, esperado,
  observado) **antes** do contorno. Contorno sem registro é proibido.
- O relatório de cada fatia diz o tempo medido de `blood check` e `blood test`
  (incremental, depois de uma linha mudada) e o que a fatia exercitou de novo.

## Consequências

**Ganha:** cada semana de trabalho responde uma pergunta sobre o Blood, com
evidência (módulo + teste + número + achado); o mesmo cálculo que dá sentido ao
projeto continua sendo a carga; um achado de linguagem pode ser reportado com
repro mínimo em vez de "deu problema".

**Perde:** a calculadora não fica "pronta como SpeedCrunch" cedo; funções
avançadas (gama, `erf`) e paridade de dados (390 constantes, unidades) saem do
caminho crítico; parte do esforço vai para documentação de cobertura e atrito,
não para feature.

**Aceito conscientemente:** o teto de precisão e o contrato de erro da fatia
valem só para o que foi implementado; se um recurso do Blood se mostrar
bloqueante, o experimento registra o achado e contorna — trocar de linguagem
ou adotar C não é decisão deste ADR.

## Governança

| O que verifica | Mecanismo | Onde roda | Falha quando |
|---|---|---|---|
| Cobertura de recursos | `docs/blood-coverage.md` com linha por recurso: código, teste e status | revisão de cada fatia | recurso marcado como coberto sem módulo+teste, ou recurso usado sem estar na checklist |
| Atrito registrado | `docs/blood-findings.md`: achado com versão, repro mínimo, esperado e observado | revisão de cada fatia e `make check` (grep de contorno sem ID) | contorno no código ou no ADR sem `BF-N` correspondente |
| Ciclo de feedback | tempo de `blood check` e `blood test` medido e anotado no relatório da fatia | relatório de fatia | fatia fecha sem número; alvo provisório: check incremental ≤ 1 s, suíte ≤ 30 s |
| Amostra correta | vetores de oráculo + property tests no que a fatia implementa (ADR-0002) | `make check` e CI | vetor diverge ou propriedade falha |
| Escopo | lista "fora da v1" do ADR conferida na revisão | revisão de fatia | feature adiada entra sem a checklist pedir |

Regra derivada no `AGENTS.md`: seção "Experimento da linguagem Blood".

## Notas

Autor: agente (OpenCode) · Criado em: 2026-12-30 · Aprovado em: —
Substitui: —
