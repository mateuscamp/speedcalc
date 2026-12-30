#!/usr/bin/env sh
# Fitness functions de fronteira, caps, ausência de FFI/C escrito e
# legibilidade (ADR-0001/ADR-0002/ADR-0003). Falha nomeando o arquivo, o valor
# encontrado e o ADR. Testado por tools/check_selftest.sh.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$ROOT"

status=0
fail() {
    echo "ARCH: $*" >&2
    status=1
}

known_pkg() {
    case "$1" in
        calc.number|calc.expr|calc.eval|calc.session|calc.ui) return 0 ;;
        *) return 1 ;;
    esac
}

# Arestas permitidas por ADR-0001 (pacote:dependência); sem curinga.
dep_allowed() {
    case "$1:$2" in
        calc.eval:calc.expr|calc.eval:calc.number) ;;
        calc.session:calc.eval) ;;
        calc.ui:calc.eval|calc.ui:calc.session|calc.ui:tui|calc.ui:terminal|calc.ui:ui.tokens|calc.ui:ui|calc.ui:ui.app) ;;
        *) return 1 ;;
    esac
    return 0
}

manifest_pkg_name() {
    tr '\n' ' ' < "$1" |
        sed -n 's/.*Package[[:space:]]*{[^{]*name:[[:space:]]*"\([^"]*\)".*/\1/p'
}

for manifest in pkg/*/package.blood; do
    [ -f "$manifest" ] || continue
    pkg=$(manifest_pkg_name "$manifest")
    if [ -z "$pkg" ]; then
        fail "$manifest: sem Package { name: ... } (ADR-0001)"
        continue
    fi
    if ! known_pkg "$pkg"; then
        fail "$manifest: pacote $pkg nao previsto no ADR-0001"
        continue
    fi
    flat=$(tr '\n' ' ' < "$manifest")

    # Dependências: cada Dep { ... } em uma linha lógica dentro do manifesto.
    deps=$(printf '%s\n' "$flat" |
        grep -o 'Dep[[:space:]]*{[^}]*}' 2>/dev/null |
        sed -n 's/.*name:[[:space:]]*"\([^"]*\)".*/\1/p' || true)
    for dep in $deps; do
        if ! dep_allowed "$pkg" "$dep"; then
            fail "$manifest: dependencia $pkg -> $dep proibida (ADR-0001)"
        fi
    done

    # Caps: number/expr/eval sem nenhuma; session so Fs, Env; sem Net/Process.
    case "$pkg" in
        calc.number|calc.expr|calc.eval)
            printf '%s' "$flat" | grep -q 'caps:[[:space:]]*\[[[:space:]]*\]' ||
                fail "$manifest: $pkg precisa de caps: [] (ADR-0001)"
            ;;
        calc.session)
            caps=$(printf '%s' "$flat" |
                sed -n 's/.*caps:[[:space:]]*\[\([^]]*\)\].*/\1/p' | head -1)
            rest=$(printf '%s' "$caps" | sed 's/\.Fs//g; s/\.Env//g; s/[, ]//g')
            if [ -n "$rest" ]; then
                fail "$manifest: calc.session com cap fora de [.Fs, .Env]: $rest (ADR-0001)"
            fi
            ;;
    esac
    if printf '%s' "$flat" | grep -Eq '\.Net\b|\.Process\b'; then
        fail "$manifest: $pkg declara Net/Process, proibido (ADR-0001)"
    fi

    # FFI: so calc.ui pode declarar ffi: Ffi {} (vazio, sem C/símbolos), e
    # allow_ffi so nas deps oficiais tui/terminal/ui/ui.app (BF-1/ADR-0002).
    if printf '%s' "$flat" | grep -q 'ffi:'; then
        if [ "$pkg" != "calc.ui" ]; then
            fail "$manifest: $pkg declara ffi no manifesto; so calc.ui com Ffi {} (ADR-0002)"
        else
            if ! printf '%s' "$flat" |
                grep -Eq 'ffi:[[:space:]]*Ffi[[:space:]]*\{[[:space:]]*\}'; then
                fail "$manifest: calc.ui ffi precisa ser exatamente Ffi {} (ADR-0002)"
            fi
            if printf '%s' "$flat" |
                grep -Eq 'c_sources|symbols:|include_dirs|c_flags|ld_flags|lib_dirs|frameworks'; then
                fail "$manifest: calc.ui declara C/simbolos no ffi; proibido (ADR-0002)"
            fi
        fi
    fi
    if printf '%s' "$flat" | grep -q 'allow_ffi'; then
        if [ "$pkg" != "calc.ui" ]; then
            fail "$manifest: $pkg declara allow_ffi; so calc.ui na cadeia oficial (ADR-0002)"
        else
            bad=$(printf '%s\n' "$flat" |
                grep -o 'Dep[[:space:]]*{[^}]*allow_ffi[^}]*}' 2>/dev/null |
                grep -Ev 'name:[[:space:]]*"(tui|terminal|ui|ui\.app)"' || true)
            if [ -n "$bad" ]; then
                fail "$manifest: calc.ui com allow_ffi fora de tui/terminal/ui/ui.app: $bad (ADR-0002)"
            fi
        fi
    fi
done

for src in $(find pkg -name '*.blood' -type f ! -name 'package.blood' | sort); do
    # Sem C/FFI escrito no código Blood do workspace.
    if grep -En 'extern[[:space:]]+service|allow_ffi|@export|@c_fn' "$src" >/dev/null 2>&1; then
        fail "$src: FFI/C em codigo calc.*, proibido (ADR-0002)"
    fi

    lines=$(wc -l < "$src")
    if [ "$lines" -ge 500 ]; then
        fail "$src: $lines linhas (teto <500, ADR-0001)"
    fi

    # Allowlist declarada: vectors.blood e dado gerado (linhas OracleCase, sem
    # logica); o teto de funcao nao se aplica ao literal oracle_cases (ADR-0002).
    case "$src" in
        pkg/number/oracle/vectors.blood) continue ;;
    esac

    # Tamanho de funcao: teto duro de 40 linhas (alvo 4-20).
    long_fns=$(awk '
        /^[[:space:]]*(pub |priv )?fn / {
            in_fn = 1; start = NR; depth = 0
            name = $0
            sub(/.*fn[[:space:]]+/, "", name)
            sub(/\(.*/, "", name)
        }
        in_fn {
            line = $0
            o = gsub(/\{/, "{", line)
            c = gsub(/\}/, "}", line)
            depth += o - c
            if (depth <= 0 && (o > 0 || c > 0)) {
                len = NR - start + 1
                if (len > 40) {
                    printf "%s:%d: funcao %s com %d linhas (teto 40, alvo 4-20; ADR-0001)\n", FILENAME, start, name, len
                }
                in_fn = 0
            }
        }
    ' "$src")
    if [ -n "$long_fns" ]; then
        printf '%s\n' "$long_fns" >&2
        status=1
    fi

    # Nomes proibidos em declaracoes (pub e priv) de funcao/struct/enum/const.
    bad_names=$(awk '
        BEGIN {
            split("data info handler manager helper utils process service base common", f, " ")
            for (i in f) forbidden[f[i]] = 1
        }
        /^[[:space:]]*(pub[[:space:]]+|priv[[:space:]]+)?(fn|struct|enum|const)[[:space:]]+/ {
            name = $0
            sub(/^[[:space:]]*(pub[[:space:]]+|priv[[:space:]]+)?(fn|struct|enum|const)[[:space:]]+/, "", name)
            sub(/[^A-Za-z0-9_.].*/, "", name)
            n = split(name, parts, ".")
            last = tolower(parts[n])
            if (last in forbidden) {
                printf "%s:%d: nome proibido `%s` (%s; ADR-0001)\n", FILENAME, NR, name, last
            }
        }
    ' "$src")
    if [ -n "$bad_names" ]; then
        printf '%s\n' "$bad_names" >&2
        status=1
    fi
done

if [ "$status" -ne 0 ]; then
    echo "ARCH: checagem de arquitetura falhou (ADR-0001/ADR-0002)" >&2
fi
exit "$status"
