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

## BF-2 — `std.os` não expõe `umask` do processo e `calc.*` não pode declarar `extern service`

- **Versão:** Blood 0.0.26 (#9278c48e)
- **Recurso:** `os.umask(0o077)` no ponto de entrada antes de criar arquivo
  (seção Segurança do `AGENTS.md`; linha de permissões em
  `docs/blood-coverage.md`).
- **Repro mínimo:** `blood map --docs "std.os.*"` e `grep -rn umask std/` no
  código do compilador: `umask` só aparece em comentários; os testes internos
  da std declaram `priv extern service ... { fn umask(mask: u32) -> u32 = "umask"; }`.
  `std.os.Libc` não tem `umask` nem `std.sys` expõe equivalente.
- **Esperado:** função pública em `std.os`/`std.sys` para fixar o `umask` do
  processo antes de qualquer criação de arquivo.
- **Obtido:** não há API pública; declarar `extern service` em pacote `calc.*`
  é proibido pela tabela de fronteiras da ADR-0001/ADR-0002 e reprovado por
  `tools/check_architecture.sh`.
- **Impacto:** o `os.umask(0o077)` literal no entrypoint não pode ser escrito
  sem furar a regra de zero C/FFI; a proteção precisa vir dos modos
  explícitos de cada criação.
- **Contorno:** `calc.session.save` cria cada diretório ausente da cadeia
  (ancestrais e folha) com `create_dir_mode` modo `0700` — sem `make_dir_all`
  sujeito a `umask` — e o arquivo via `AtomicFile` modo `0600`; `load` recusa
  arquivo/pai frouxo e symlink. A UI só cria arquivo por `calc.session.save`.
  Coberto pelos testes de permissão de `session_tests.blood` (inclusive sob
  `umask 0000`); falta o `umask` global de defesa em profundidade.
- **Issue/PR:** não reportado ainda.

## BF-3 — `blood bench` aceita benchmark que nunca chama `step()` e reporta 0 ns

- **Versão:** Blood 0.0.26 (#9278c48e)
- **Recurso:** `blood bench` / `std.perf.Bencher.step` (linha de `blood bench`,
  `docs/blood-coverage.md`).
- **Repro mínimo:** em cópia descartável, trocar `while b.step()` por
  `while false` em `pkg/number/bench.blood::bench_add` e rodar
  `blood bench -k bench_add`: sai 0 e imprime `calc.number.bench_add 0.00 0.00
  1.9 MiB` (`bench: 1 benchmark (-O3)`).
- **Esperado:** `blood bench` recusar/falhar um benchmark cujo loop não executou
  nenhuma iteração, em vez de publicar 0 ns como medição.
- **Obtido:** exit 0, `median ns/iter = 0.00` e `p95 = 0.00` para o benchmark
  mutado; os demais `bench_*` mostram valores > 0.
- **Impacto:** um benchmark com `step()` removido/errado passa despercebido
  como "infinitamente rápido"; `make bench` não serve de fitness function
  sozinho.
- **Contorno:** `pkg/number/bench_tests.blood` cobre `@budget`/contadores; a
  entrega rodou `make bench` manualmente e conferiu medianas > 0 (não é gate
  automático — `make gate` não executa `blood bench`). O corpo dos `bench_*`
  chama `b.step()` no laço; nenhum contorno de código no produto.
- **Risco aceito:** não há fitness function automática para loop vazio nem
  parsing da tabela do `blood bench` (benchmark de tempo ruidoso em CI); a
  guarda é revisão manual + conferência das medianas > 0 na entrega. Se um
  refactor tirar `b.step()`, `make check` segue verde.
- **Issue/PR:** não reportado ainda.
