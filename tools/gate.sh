#!/usr/bin/env sh
# Gate de entrega (AGENTS.md): evidência da branch preenchida, sem segredo,
# make check verde e fitness functions falsificadas. Chamado por `make gate`,
# pelo hook pre-commit e pelo pre-push.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

status=0
fail() {
    echo "GATE: $*" >&2
    status=1
}

BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "sem-branch")
if [ "$BRANCH" = "HEAD" ]; then
    fail "HEAD destacado: crie/use uma branch antes de commitar (AGENTS.md)"
    EVID="docs/gates/HEAD.md"
else
    SAFE=$(printf '%s' "$BRANCH" | tr '/' '-')
    EVID="docs/gates/$SAFE.md"
fi

if ! git ls-files --error-unmatch "$EVID" >/dev/null 2>&1; then
    fail "falta $EVID no indice: copie docs/gates/TEMPLATE.md e preencha (AGENTS.md)"
else
    for sec in "Vermelho" "Erro deliberado" "make check" "Revisão de código" "Revisão de engenharia" "Code audit" "Pendências"; do
        if ! grep -q "^## $sec\$" "$EVID"; then
            fail "$EVID: secao obrigatoria ausente: ## $sec"
        fi
    done
    body=$(sed 's/^## .*//' "$EVID")
    if printf '%s' "$body" | grep -Eq 'PREENCHER|TODO|TBD|\{\{|<preencher>'; then
        fail "$EVID: ainda contem marcador de template (PREENCHER/TODO/TBD/{{...}})"
    fi
    for sec in "Vermelho" "Erro deliberado" "make check" "Revisão de código" "Revisão de engenharia" "Code audit" "Pendências"; do
        content=$(awk -v h="## $sec" '
            $0 == h { on = 1; next }
            on && /^## / { exit }
            on { print }
        ' "$EVID" | tr -d '[:space:]')
        if [ -z "$content" ]; then
            fail "$EVID: secao vazia: ## $sec"
        fi
    done
fi

sh tools/check_secrets.sh || status=1

if [ "$status" -eq 0 ]; then
    if ! make check; then
        fail "make check reprovou"
    fi
    if ! sh tools/check_selftest.sh; then
        fail "check_selftest.sh reprovou (fitness function sem dentes)"
    fi
fi

if [ "$status" -ne 0 ]; then
    echo "GATE: bloqueado. Preencha $EVID e rode make gate; pedido de commit/PR nao pula o gate (AGENTS.md)." >&2
fi
exit "$status"
