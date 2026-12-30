# Gate de entrega — feat/session-ui-umask

## Vermelho

TDD: `load_or_empty` nasceu como stub que devolvia sessão vazia; o teste
`load_or_empty loads an existing session` falhou na asserção
`assert got == want` (`session_tests.blood:254`, `0 != 1`). Na UI, com
`State.open` devolvendo estado vazio e `submit` sem chamar `save`, 4 testes
novos falharam por asserção: `open restores history from session file`
(`0 != 1`), `open refuses loose session file and reports error`
(`"" != "permissões da sessão inseguras"`), `session save failure is shown and
keeps history` (`"" != "permissões da sessão inseguras"`) e `submitted
expression is saved to session file` (arquivo inexistente). Na base `main`,
os testes novos de session/UI não compilam (API `load_or_empty`, `State.open`,
`calc.session` ausentes), então a prova de regressão foi feita por mutação em
cópia descartável `/tmp/opencode/mut-final` depois do código final:
`m1` não atribuir `state.session = s` derruba 2 testes de UI na asserção
(`ui_tests.blood:74` e `:119`); `m2` gravar sessão vazia derruba 3
(`ui_tests.blood:95`, `:119`, `:274`); `m3` criar ancestral com `0755` derruba
2 de session (`session_tests.blood:28` e `:105`); `m4` remover o fallback de
arquivo ausente em `load_or_empty` derruba `load_or_empty returns empty
session when file is missing` na asserção (`session_tests.blood:243`); `m5`
manter `session_path` após erro de load derruba 4 testes de UI (`:154`, `:174`,
`:196`, `:211`). Todas restauradas e a suíte voltou a 74/74.

## Erro deliberado

Erro deliberado durante o ciclo: trocar `State.open` para não atribuir
`state.session = s` reprovou na asserção `open restores history from session
file` (`ui_tests.blood:74`, `0 != 1`); restaurado, verde. As mutações `m1..m5`
acima confirmam cada correção das revisões. Fitness functions:
`make check-selftest` → `SELFTEST ok: 12 casos (1 verde + 11 violacoes
reprovadas)`.

## make check

Snapshot final: `nix develop -c make check` verde — `blood check` ok; 74
testes (`picked=74 passed=74 failed=0`, number 23, expr 9, eval 9, session 17,
ui 16); `blood lint` 0 achados; `tools/check_architecture.sh` ok. `make
check-selftest` → 12 casos; `make secrets` ok. Tempos medidos após 1 linha de
comentário mudada: `blood check` 35 ms; `blood test` 593 ms. Extra:
`umask 0000` + `blood test calc.session` → 17/17 (ancestrais/folha 0700 e
arquivo 0600 mesmo com umask permissivo). Smoke manual em PTY com
`XDG_DATA_HOME=/tmp/opencode/sc-smoke`: `1+2*3` → `1+2*3 = 7`, saída 0,
`session.json` criado com `-rw-------` em diretório `drwx------`, JSON
`{"entries":[{"expression":"1+2*3","result":"7"}]}`; segunda execução exibiu
`1+2*3 = 7` restaurado.

## Revisão de código

Revisão em subagente separado no diff: 5 achados, todos corrigidos —
`RC-1` teste de arquivo ausente engolia falha no `catch` (agora exige `.Ok`
e falha em `.Err`); `RC-2` load inválido sobrescrevia o arquivo no primeiro
Enter (agora `State.open` limpa `session_path` e guarda `session_warning`;
testes provam que o arquivo permanece); `RC-3` symlink pendente retornava
sessão vazia (`load_or_empty` usa `lstat` antes de `load`; teste de symlink
pendente); `RC-4` lacunas de FT (adicionados JSON inválido, UTF-8 inválido,
symlink pendente, append em sessão restaurada e `TooLarge`); `RC-5` checklist
voltou a citar `set_file_mode` em `write_private` dos testes.

## Revisão de engenharia

Revisão em subagente separado no mesmo diff: `RE-1` (load inválido
sobrescrito) corrigido junto com `RC-2`; `RE-5` (teste de ausente engolindo
falha) corrigido junto com `RC-1`; `RE-6` (`State.open("")` silencioso) agora
retorna `caminho da sessão inválido` com teste. `A-2` da auditoria também
coberto: `create_private_chain` cria cada ancestral ausente com `0700` em vez
de `make_dir_all`. Abertos como dívida declarada: `RE-2` (save síncrono O(n)
por Enter e histórico sem teto de entradas em memória; desenho de debounce/
limite fica para fatia de desempenho/bench), `RE-3` (TOCTOU entre `lstat`/
`exists`/load e falta de lock entre instâncias), `RE-4` (arquivo >1 MiB em
`load` vira `Error.Io` em vez de `TooLarge`; mensagem da UI é genérica).

## Code audit

Auditoria em subagente separado no diff: alegações C-1..C-6 confirmadas com
ressalvas. `A-1` (teste de `load_or_empty` cego) corrigido sem `catch`;
`A-2` (ancestrais via `make_dir_all` ficavam 0777 sob umask 0000) corrigido
com `create_private_chain` 0700 e verificado sob `umask 0000` (17/17);
`A-3` (sobrescrita após load inválido) corrigido junto com `RC-2`/`RE-1`;
`A-4` (docs parciais) corrigido: README lista `pkg/session/` e status 0.2.0,
`docs/blood-coverage.md` registra a Fatia 7 com 74 testes, tempos e dívidas;
`A-5` (branch sem evidência) atendido com este arquivo no índice e
`make gate` verde. Mutações `m1..m5` acima confirmam o vermelho das
correções em cópia descartável. Alegações conferidas: 74 testes (23/9/9/17/16),
lint 0, arch ok, `umask 0000` 17/17 de session, BF-2 sem `umask` público.

## Pendências

- `RE-2`: save síncrono O(n) por Enter, redesenho do histórico a cada tecla e
  ausência de teto de entradas em memória; resolver junto com `blood bench`
  (limite/truncamento de histórico e agrupamento de gravação).
- `RE-3`: TOCTOU de `lstat`/`exists` e concorrência entre duas instâncias
  (sem lock de arquivo); aceito para v1 de instância única.
- `RE-4`: arquivo de sessão > 1 MiB em `load` reporta `Error.Io` (a UI mostra
  "erro ao acessar a sessão"); distinguir `TooLarge` no load se `Stat.len` ou
  `IoKind` públicos permitirem.
- `BF-2`: `umask(0o077)` global segue impossível sem API na std ou FFI banida;
  modos explícitos 0600/0700 em toda criação e recusa em `load` são o contorno.
- `MemFs`/fuzz em `calc.session`, `pkg/ui` nativo (BF-1) e CI remoto seguem
  fora desta fatia.
