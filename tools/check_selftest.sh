#!/usr/bin/env sh
# Falsificação das fitness functions de tools/check_architecture.sh: cada caso
# injeta uma violação numa cópia descartável e exige que o script reprove.
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
WORK=$(mktemp -d "${TMPDIR:-/tmp}/speedcalc-selftest.XXXXXX")
trap 'rm -rf "$WORK"' EXIT INT TERM

make_case() {
    dir="$WORK/$1"
    mkdir -p "$dir/tools" "$dir/pkg"
    cp -R "$ROOT/pkg/." "$dir/pkg/"
    cp "$ROOT/tools/check_architecture.sh" "$dir/tools/"
}

expect_green() {
    make_case "$1"
    if [ "${2:-}" != "" ]; then
        eval "$2"
    fi
    if ! sh "$WORK/$1/tools/check_architecture.sh" >"$WORK/$1/out" 2>"$WORK/$1/err"; then
        echo "SELFTEST: caso $1 deveria passar" >&2
        cat "$WORK/$1/err" >&2
        exit 1
    fi
}

expect_red() {
    make_case "$1"
    eval "$2"
    if sh "$WORK/$1/tools/check_architecture.sh" >"$WORK/$1/out" 2>"$WORK/$1/err"; then
        echo "SELFTEST: caso $1 deveria reprovar (ADR-0001/ADR-0002)" >&2
        exit 1
    fi
}

expect_green baseline

expect_red dep_forbidden '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    deps: [Dep { name: \"calc.ui\" }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red dep_cycle '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    deps: [Dep { name: \"calc.expr\" }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red verify_as_dep '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    deps: [Dep { name: \"verify\", source: .Blood }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red test_dep_forbidden '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    test_deps: [Dep { name: \"calc.eval\" }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red dep_space_before_colon '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    deps: [Dep { name : \"calc.ui\" }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red test_dep_non_official_source '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    test_deps: [Dep { name: \"verify\", source: .Path { path: \"../fake\" } }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_green test_deps_comment_bracket '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    // comentario com ] e // dentro\n    test_deps: [Dep { name: \"verify\", source: .Blood }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red test_dep_nested_brackets '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    test_deps: [Dep { name: \"verify\", source: .Blood }, Dep { name: \"calc.eval\", caps: [] }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_green test_deps_nested_brackets_green '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    test_deps: [Dep { name: \"verify\", source: .Blood, caps: [] }]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red ffi_in_number '
    printf "Package {\n    name: \"calc.number\"\n    caps: []\n    ffi: Ffi {}\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red ffi_c_sources_in_ui '
    sed -i "s/ffi: Ffi {}/ffi: Ffi { c_sources: [\"x.c\"] }/" "$dir/pkg/ui/package.blood"'

expect_red allow_ffi_outside_chain '
    printf "Package {\n    name: \"calc.eval\"\n    caps: []\n    deps: [\n        Dep { name: \"calc.number\", allow_ffi: true }\n    ]\n}\n" \
        > "$dir/pkg/eval/package.blood"'

expect_red net_cap '
    mkdir -p "$dir/pkg/session"
    printf "Package {\n    name: \"calc.session\"\n    caps: [.Fs, .Net]\n}\n" \
        > "$dir/pkg/session/package.blood"'

expect_red caps_not_empty '
    printf "Package {\n    name: \"calc.number\"\n    caps: [.Fs]\n}\n" \
        > "$dir/pkg/number/package.blood"'

expect_red priv_forbidden_name '
    printf "\npriv fn helper() -> u64 { 1u64 }\n" >> "$dir/pkg/expr/ast.blood"'

expect_red file_too_long '
    i=0
    while [ "$i" -lt 501 ]; do
        printf "// linha\n" >> "$dir/pkg/expr/ast.blood"
        i=$((i + 1))
    done'

expect_red fn_too_long '
    printf "priv fn huge() {\n" > "$dir/pkg/expr/too_long.blood"
    i=0
    while [ "$i" -lt 45 ]; do
        printf "    let x = 1\n" >> "$dir/pkg/expr/too_long.blood"
        i=$((i + 1))
    done
    printf "}\n" >> "$dir/pkg/expr/too_long.blood"'

expect_red extern_service_in_code '
    printf "\nextern service X { fn f() -> u64 = \"f\" }\n" >> "$dir/pkg/expr/ast.blood"'

echo "SELFTEST ok: 19 casos (3 verdes + 16 violacoes reprovadas)"
