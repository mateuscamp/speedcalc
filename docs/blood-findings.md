# Diário de atrito do Blood

Registro de bugs, limitações, estranhezas de API e atritos de ergonomia
encontrados durante o experimento (ADR-0003). Todo contorno no código precisa
citar o `BF-N` correspondente. Um achado é um fato observado, não uma
conclusão sobre a linguagem.

Entry template:

```markdown
## BF-N — título curto

- **Versão:** Blood 0.0.26 (#9278c48e)
- **Recurso:** o que estava sendo exercitado (linha de `blood-coverage.md`)
- **Repro mínimo:** arquivo/código/comando que reproduz em cópia descartável
- **Esperado:** o que o guia/documentação ou a intuição da linguagem diz
- **Obtido:** mensagem/trap/comportamento exato
- **Impacto:** o que impediu ou faria mudar de desenho
- **Contorno:** como o projeto seguiu (ou "nenhum; bloqueou a fatia")
- **Issue/PR:** link, se reportado
```

## BF-1 — Pacote externo com C não compila no NixOS: headers do clang em `/nix/store` ficam fora dos roots de sistema

- **Versão:** Blood 0.0.26 (#9278c48e, vintage #33f2e756)
- **Recurso:** dependência oficial `ui` (C sources + `allow_ffi`) e, em geral,
  qualquer pacote externo com C num host NixOS (`ui` no README/ADR-0003).
- **Repro mínimo:** workspace com
  `Dep { name: "ui", source: .Blood, allow_ffi: true, allow_callbacks: ["blood_ui_live_relayout_cb"] }`
  e um teste que usa `ui.Scene`; rodar `blood test` (ou `blood build calc.ui.main`).
- **Esperado:** o pacote oficial `ui` compila seus C sources e o teste roda
  headless.
- **Obtido:** `native link refused external package ui (.../linux/wayland_stubs.c):
  /nix/store/...-clang-wrapper-21.1.8/resource-root/include/__stddef_header_macro.h
  resolves outside package root (.../pkgs/<hash>) (to
  /nix/store/...-clang-21.1.8-lib/lib/clang/21/include/__stddef_header_macro.h):
  errno 1`. Com `BLOOD_CC` apontando para o clang desempacotado o erro muda para
  `/nix/store/...-clang-21.1.8-lib/lib/clang/21/include/__stddef_header_macro.h
  is outside package root ...: I/O errno 1`.
- **Causa lida no compilador:** o confinamento de pacote externo
  (`compiler/emit/native/probe/paths.blood`, `np_system_header_roots`) só
  aceita headers de sistema em `/usr/include`, `/usr/local/include`,
  `/usr/lib/clang`, `/usr/lib64/clang`, `/usr/lib/gcc`, `/usr/lib64/gcc` e
  Homebrew. No NixOS não existe `/usr/include`; o clang e seus headers vivem em
  `/nix/store`, e o wrapper do nixpkgs aponta `resource-root/include` com
  symlinks para `clang-lib`. Os dois caminhos ficam fora desses roots.
- **Impacto:** `pkg/ui` (grade nativa) e qualquer dependência externa com C
  ficam bloqueados no host NixOS com 0.0.26; a interface da v1 não pode usar
  `pkg/ui` aqui.
- **Contorno:** a v1 usa a interface TUI em `pkg/tui` (a cadeia `tui` →
  `terminal`/`ui.tokens`/`ui.doc`/`fuzzy` não tem `c_sources` no Linux; o
  `terminal` só declara símbolos FFI do runtime), com `tui.TestApp` headless.
  `pkg/ui` fica adiado até o Blood reconhecer headers do Nix store ou o projeto
  rodar num ambiente FHS.
- **Issue/PR:** não reportado ainda.
