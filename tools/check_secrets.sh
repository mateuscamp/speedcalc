#!/usr/bin/env sh
# Barreira mínima de repositório público: nenhum arquivo rastreado no índice
# pode ser segredo/ambiente/sessão nem conter padrões de credencial.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

status=0
fail() {
    echo "SECRETS: $*" >&2
    status=1
}

files=$(git ls-files)
if [ -z "$files" ]; then
    echo "SECRETS: nenhum arquivo rastreado (índice vazio)" >&2
    exit 1
fi

# Nomes proibidos no índice (exceto .env.example).
for f in $files; do
    base=$(basename -- "$f")
    case "$f" in
        */secrets/*|secrets/*)
            fail "$f: diretorio secrets/ rastreado (AGENTS.md)" ;;
    esac
    case "$base" in
        .env|.env.*)
            [ "$base" = ".env.example" ] || fail "$f: arquivo de ambiente rastreado" ;;
        *.pem|*.key|*.p12|*.pfx|*.secret|session.json|*.session.json|id_rsa|id_ed25519)
            fail "$f: arquivo sensivel rastreado" ;;
    esac
done

# Padrões de credencial em qualquer arquivo rastreado.
patterns='ghp_[A-Za-z0-9]{30,}|gho_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{20,}|AKIA[0-9A-Z]{16}|-----BEGIN [A-Z ]*PRIVATE KEY-----|sk-[A-Za-z0-9]{32,}'
hits=$(printf '%s\n' "$files" |
    while IFS= read -r f; do
        [ -f "$f" ] || continue
        grep -InE "$patterns" "$f" 2>/dev/null || true
    done)
if [ -n "$hits" ]; then
    printf '%s\n' "$hits" >&2
    fail "padrao de credencial encontrado em arquivo rastreado"
fi

exit "$status"
