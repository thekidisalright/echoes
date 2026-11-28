# Plano da reescrita (v1) — arquivado

Fases 0–7 da reescrita em Flutter, concluídas: Fases 0–6 na release **1.0.0** (2026-11-16) e Fase 7 na **1.1.0** (2026-11-28).
Mantido como histórico, sem edição. O plano atual e o "Registro de decisões" ficam em [`docs/PLAN.md`](../PLAN.md).

---

## Fase 0 — Preparação e spike de risco

Objetivo: provar que as três peças de plataforma funcionam juntas **antes** de construir qualquer coisa em cima.

### 0.1 Branch e limpeza
- [x] `git switch -c flutter-rewrite` a partir de `main` (os .md desta documentação vêm junto).
- [x] Remover todos os arquivos do projeto Expo: `app/`, `components/`, `contexts/`, `src/`, `types/`, `android/`, `.expo/`, `node_modules/`, `package.json`, `package-lock.json`, `app.json`, `babel.config.js`, `metro.config.js`, `tailwind.config.js`, `global.css`, `*.d.ts`, `eslint.config.js`, `tsconfig.json`, `.vscode/settings.json` (se for específico de RN).
- [x] **Manter:** `README.md`, `CLAUDE.md`, `docs/`, `.git/`, `assets/images/icon.png`, `assets/images/android-icon-*.png`, `assets/images/splash-icon.png`.
- [x] `flutter create --org dev.alexandre --project-name echoes --platforms android .`
- [x] Ajustar `.gitignore` para Flutter.
- [x] Commit: `chore: substituir projeto Expo por projeto Flutter`.

### 0.2 Spike (código descartável em `lib/spike/`, removido no fim da fase)
- [x] Adicionar `docman`, `metadata_audio`, `just_audio`.
- [x] Botão que escolhe uma pasta via SAF com permissão persistente.
- [x] Listar recursivamente os `.mp3/.m4a/.m4b` e imagens da pasta.
- [x] Ler metadados (título, álbum, artista, faixa, duração, capa embutida) de um `.mp3` e de um `.m4b` **a partir da URI `content://`**. *(245 arquivos, 0 falhas; M4B de 720 MB com título, autor, capa e 23 capítulos em 1,3 s)*
- [x] Tocar o primeiro arquivo com just_audio a partir da URI e fazer seek para 1:00. *(usa o maior arquivo, já que o primeiro tinha 18 s)*
- [x] Fechar e reabrir o app: a permissão da pasta continua válida e a listagem funciona sem escolher de novo.

**Se algo falhar:**
- `metadata_audio` não aceita URI/stream → testar `flutter_taglib`; se nenhum aceitar, ler via stream os primeiros ~512 KB (cabeçalhos ID3/MP4) e os últimos KB, ou copiar temporariamente para o cache, ler e apagar.
- `docman` não lista recursivamente ou não persiste → testar `saf`.
- Registrar a escolha final em "Registro de decisões" abaixo e atualizar `docs/ARCHITECTURE.md`.

**Aceite da Fase 0:** ✅ concluído em 2026-11-16 (aparelho: Android 15). Os 6 itens do spike funcionam num aparelho físico; decisões registradas; `lib/spike/` removido.

---

## Fase 1 — Fundação

- [x] Adicionar pacotes definitivos (ver `docs/ARCHITECTURE.md` → Pacotes).
- [x] `analysis_options.yaml` com `flutter_lints` + regras extras: `prefer_const_constructors`, `prefer_final_locals`, `always_declare_return_types`, `avoid_print`, `require_trailing_commas`, `unawaited_futures`.
- [x] Estrutura de pastas completa conforme `docs/ARCHITECTURE.md` (pastas vazias com `.gitkeep` quando necessário).
- [x] Fontes Cormorant Garamond 400/500/700 em `assets/fonts/` e registradas no `pubspec.yaml`.
- [x] `app/theme/` com todos os tokens de `docs/UI.md`; `ThemeData` escuro.
- [x] `app/strings.dart` com todos os textos de `docs/FEATURES.md`.
- [x] `app/router.dart` com as rotas: `/` (biblioteca), `/player` (modal de baixo), `/chapters`, `/manage`, `/settings` — telas placeholder.
- [x] `core/utils/`: `natural_sort`, `file_names` (`cleanTitle`, `parseTrackNumber`, `isAudio`, `isImage`, `isPreferredCover`), `duration_format` — **com testes unitários** cobrindo os exemplos de `docs/FEATURES.md` 1.3.
- [x] Ícone do app e splash a partir dos assets mantidos; nome "Echoes".

**Aceite:** ✅ concluído em 2026-11-16 (Android 15; ícone na home a conferir pelo usuário). App abre no tema escuro com o título "Echoes" em Cormorant; navegação entre placeholders funciona; `flutter analyze` limpo; testes de utils passando.

---

## Fase 2 — Banco de dados

- [x] Tabelas drift conforme `docs/DATA_MODEL.md`, `schemaVersion = 1`, `foreign_keys = ON`.
- [x] `LibraryRepository`: `saveScannedSource`, `removeSource`, `updateBookDetails`, `resetBookDetails`, `watchLibrary`, `watchContinueListening`, `watchSources`, `chaptersOf`, `getBook`.
- [x] `ProgressRepository` (pode ficar dentro do player): `saveProgress`, `getProgress`, `touchLastPlayed`.
- [x] `BookmarkRepository`: `add`, `remove`, `watchByBook`.
- [x] `SettingsRepository`: `lastPlayedBookId`, `librarySort`.
- [x] `CoverStore` (`core/files/`).
- [x] Testes com banco em memória: reimportação preserva `custom*` e progresso; livros/capítulos ausentes no novo scan são removidos; progresso apontando para capítulo removido é reposicionado; remoção de origem faz cascade.

**Aceite:** ✅ concluído em 2026-11-16. 32 testes novos de repositório e `CoverStore` passando (61 no total); `flutter analyze` limpo.

---

## Fase 3 — Importação

- [x] Interface `StorageGateway` + implementação SAF definida na Fase 0.
- [x] Interface `MetadataReader` + implementação definida na Fase 0.
- [x] `LibraryScanner` puro (recebe gateway + reader): agrupamento por pasta, modos `oneBook`/`booksInFolders`, ordenação, regras de título/autor/capa, `skipUris`, stream de `ImportProgress`.
- [x] `ImportService`: `importFolder(mode)`, `importFiles()`, `rescan(source)`, `remove(source)`, `refreshAvailability()`.
- [x] Providers de importação (estado: ocioso / importando com mensagem / erro tipado).
- [x] Testes do scanner com `FakeStorageGateway` + `FakeMetadataReader`: árvore aninhada nos dois modos, ordenação com e sem número, prioridade de capa, arquivo com metadado ilegível, arquivos já existentes em outra origem.

**Aceite:** ✅ concluído em 2026-11-16 (Android 15). 31 testes novos de scanner, `ImportService` e URIs SAF (92 no total). No aparelho, pela tela provisória de Gerenciar: `Download/Audiobooks` em "Cada pasta é um livro" → 3 livros, 245 capítulos (todos com duração), 2 capas, em 16,4 s; atualizar a origem: 11,2 s. Banco conferido copiando o `echoes.sqlite` com `run-as`.

---

## Fase 4 — Motor de áudio

- [x] Configuração Android do audio_service (manifest, `AudioServiceActivity`, permissões, canal de notificação "Reprodução").
- [x] `audio_session` com preset `speech`.
- [x] `EchoesAudioHandler`: fila de `MediaItem` por capítulo; `play`, `pause`, `seek`, `skipToNext`, `skipToPrevious` (regra dos 3 s), `skipToQueueItem`, `fastForward`/`rewind` de 15 s; ações da notificação conforme `docs/FEATURES.md` §8; publica `playbackState` e `mediaItem`.
- [x] Carregar livro com **índice e posição iniciais** no carregamento da fonte (sem timers).
- [x] `PlaybackController` + providers: livro atual, capítulo atual, posição, duração, tocando, buffering.
- [x] `ProgressSaver` com todas as regras de `docs/ARCHITECTURE.md` → "Salvar progresso", incluindo `AppLifecycleState`.
- [x] Reabrir último livro (sem tocar) na inicialização.
- [x] Fim do último capítulo: pausa e mantém o livro carregado.
- [x] Testes do `ProgressSaver` e da regra de capítulo anterior com um player fake.

**Aceite (aparelho físico):** tocar, pausar e pular pela notificação e pela tela de bloqueio; bloquear a tela por 10 min e o áudio continua; remover o app do multitarefa e reabrir → volta no capítulo e posição certos (diferença ≤ 10 s); desconectar fone pausa.

✅ concluído em 2026-11-16 (Android 15, Xiaomi), com telas provisórias de lista e de player: os quatro itens conferidos pelo usuário. No banco, depois de reabrir: Misery no 6º capítulo, 837 s, `lastPlayedBookId` correto. 105 testes passando (13 novos: regras de navegação e `ProgressSaver`).

---

## Fase 5 — Telas

Seguir `docs/FEATURES.md` e `docs/UI.md` à risca. Ordem:

- [x] 5.1 Gerenciar biblioteca (botões, banner de progresso, lista de origens, atualizar, remover com confirmação, diálogo de modo).
- [x] 5.2 Biblioteca: cabeçalho, banner, Continue ouvindo, busca, chips de ordenação, grade responsiva, estado vazio, origem indisponível.
- [x] 5.3 MiniPlayer (com barra de progresso fina).
- [x] 5.4 Player: capa, textos, SeekBar, controles, linha de ações, gesto de arrastar para fechar.
- [x] 5.5 Capítulos e marcadores (com rolagem até o capítulo atual).
- [x] 5.6 Diálogo de edição de livro (capa via `image_picker` + `CoverStore`, restaurar dados originais).
- [x] 5.7 Configurações (ordenação + Sobre).

**Aceite:** todos os fluxos de `docs/FEATURES.md` §1–§7 executáveis no aparelho; sem textos fora de `strings.dart`; sem cores fora de `colors.dart`.

✅ aceito pelo usuário em 2026-11-16 (Android 15, Xiaomi), com quatro pendências registradas para corrigir antes da Fase 6 (ver `docs/HANDOFF.md` → Estado atual): tocar num marcador não volta ao Player; arrastar o Player para baixo falha na maioria dos livros; origens "Arquivos selecionados" não se distinguem em Gerenciar; não há splash/tela de carregamento enquanto o app abre. 131 testes passando; nenhuma cor fora do tema nem texto fora de `strings.dart`.

---

## Fase 6 — Timer de sono, marcadores e acabamento

- [x] `SleepTimerService`: por minutos (com tempo restante exposto) e fim de capítulo; folha inferior; cancelar.
- [x] Marcadores no Player (feedback "Salvo") e na tela de capítulos (ir para, remover).
- [x] Animações de rota conforme `docs/UI.md` → Movimento.
- [x] Acessibilidade: `Semantics` com rótulos em todos os botões de ícone; ação de toque longo anunciada como "Editar audiobook"; áreas de toque ≥ 44.
- [x] Revisão de desempenho: biblioteca com 200+ livros rolando sem travar (capas com `cacheWidth`); importação de pasta grande não congela a UI (leitura de metadados fora da thread de UI se necessário).
- [x] Build release assinado (`flutter build apk --release`) instalado e testado.

**Aceite (checklist manual final):**
- [x] Importar pasta nos dois modos
- [x] Importar arquivos soltos
- [x] Reimportar após adicionar e remover arquivos na pasta
- [x] Remover origem enquanto um livro dela toca
- [x] Editar título/autor/capa e reimportar — edição preservada
- [x] Timer de 15 min e timer de fim de capítulo
- [x] Criar, usar e remover marcador
- [x] Reiniciar o aparelho → biblioteca disponível sem escolher pastas de novo
- [x] Revogar a permissão da pasta nas configurações do Android → origem aparece como indisponível (o Android não revoga permissão de pasta pelas configurações; testado renomeando a pasta)

✅ aceito pelo usuário em 2026-11-16 (Android 15, Xiaomi, build release assinado). Release: abertura a frio 1,2–2,3 s; importação de 245 arquivos em 13,6 s sem quadros perdidos. Profile com 250 livros: 2,0% de quadros acima de 16 ms. 150 testes passando.

---

## Fase 7 — Extras (opcionais, só após a paridade)

- [x] Velocidade de reprodução por livro (adicionar coluna `playbackSpeed` em `books` → migração para `schemaVersion = 2`).
- [x] Capítulos internos de M4B (usar `startMs`/`endMs`; o handler recorta a fonte por capítulo).
- [x] Marcar como concluído e filtro de concluídos (coluna `completedAt` em `books` → `schemaVersion = 3`).
