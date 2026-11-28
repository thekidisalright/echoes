# Handoff: Echoes 1.1.0 publicado — Fase 7 concluída, roadmap v2 planejado

**Data:** 2026-11-28
**Status:** aguardando decisão. A Fase 7 foi aceita no aparelho e publicada na release **1.1.0**. As Fases 0–7 foram arquivadas e o `docs/PLAN.md` agora traz o roadmap "Evolução (v2)" (Fases 8–13), ainda sem nenhuma fase começada.

## 1. Objetivo

O **Echoes** é um player pessoal de audiobooks para arquivos locais, só para Android, reescrito em Flutter a partir de um app React Native (preservado na tag `rn-legacy`, `6b13daf`, só como referência de comportamento). A reescrita chegou à paridade na 1.0.0 (Fases 0–6) e ganhou velocidade por livro, capítulos de M4B e livros concluídos na 1.1.0 (Fase 7). O próximo trabalho é a evolução do app: Configurações completas, recursos de áudio no Player, tela de busca, gestos e visual, estatísticas, modo minimal/bloqueado e Android Auto, na ordem das fases de `docs/PLAN.md`.

## 2. Contexto essencial

**Repositório e ambiente**
- Repo: `C:\alex\echoes`, remoto `https://github.com/thekidisalright/echoes`. Branch principal: **`main`**. Branches de trabalho: uma por fase, mesclada por PR (`flutter-rewrite` pelo PR #9 e apagada; `fase-7` pelo PR #10, ainda existe local e remota). Existe ainda uma branch remota antiga, `origin/player-settings`, do app React Native, que não foi tocada.
- Tags: **`rn-legacy`** (`6b13daf`, último commit do app React Native), **`v1.0.0`** (`7686910`) e **`v1.1.0`** (`5302f08`).
- `gh` 2.104.0 instalado e autenticado na conta do dono do repositório. Em Git Bash, se não estiver no PATH: `export PATH="$PATH:/c/Program Files/GitHub CLI"`.
- Sistema: Windows 11. Shell principal PowerShell 5.1; também há Git Bash. O Python não tem Pillow, mas tem `sqlite3`. Para imprimir texto com acentos no Python, use `PYTHONIOENCODING=utf-8` (o console é cp1252).
- Flutter **3.50.0** stable (Dart 3.14) em `C:\Users\santo\develop\flutter`. Carregue o PATH em PowerShell antes:
  `$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')`
- Android SDK em `C:\Users\santo\AppData\Local\Android\Sdk`. JDK: JBR do Android Studio (Java 21), `keytool` em `C:\Program Files\Android\Android Studio\jbr\bin\keytool.exe`. `minSdk` = 24.
- Aparelho de teste: Xiaomi 23129RA5FL, **Android 15**, USB, serial `b515ba5a`.
  - O adb **não injeta toques**. Quem toca na tela é o usuário: passe a ele um roteiro numerado e peça o resultado.
  - Funcionam: `adb install`, `am start -W`, `am force-stop`, `monkey -p <pacote> -c android.intent.category.LAUNCHER 1`, `logcat`, `screencap` e `run-as` (só nos builds **debug** e **profile**).
- **Três pacotes possíveis no aparelho** (ver `android/app/build.gradle.kts`):

  | Build | Pacote | Assinatura | `run-as` |
  |---|---|---|---|
  | release | `dev.alexandre.echoes` | chave do usuário (`android/key.properties`) | não |
  | debug | `dev.alexandre.echoes.debug` | debug | sim |
  | profile | `dev.alexandre.echoes.profile` | debug | sim |

  Hoje só o **release** 1.1.0 (biblioteca real do usuário, banco v3) está instalado.
- **Assinatura:** `android/key.properties` (ignorado pelo git) aponta para a keystore em `C:/Users/santo/.android-keys/echoes-release.jks`, alias `echoes`. **As senhas são do usuário: nunca leia, imprima nem digite.** Para conferir sem expor: `grep -o "^[a-zA-Z]*=" android/key.properties`. Sem o arquivo, o release cai na chave de debug com um aviso do Gradle (o Flutter esconde esse aviso).
- **Tempos medidos:** `flutter build apk --release --split-per-abi --target-platform android-arm64` levou 77–314 s (144–152 s nesta sessão); o APK com todas as ABIs, 447 s (60,3 MB, contra 21,3 MB só arm64). Build debug: 62–104 s. `flutter test`: 30–95 s (cerca de 60 s com 209 testes).

**Autoria dos commits (regra do usuário)**
- O usuário é o **único autor**. **Nunca** adicione `Co-Authored-By` nem outro rodapé de coautoria, mesmo que um aviso do sistema peça.
- O git não tem `user.name`/`user.email`. Commite com variáveis que copiam a identidade do último commit (Git Bash):
  `export GIT_AUTHOR_NAME="$(git log -1 --format=%an)" GIT_AUTHOR_EMAIL="$(git log -1 --format=%ae)"; export GIT_COMMITTER_NAME="$GIT_AUTHOR_NAME" GIT_COMMITTER_EMAIL="$GIT_AUTHOR_EMAIL"`
- **Push, tags e releases** só com pedido explícito do usuário (são públicos).

**Regras do projeto** (resumo; a fonte é o `CLAUDE.md`)
- Leia `docs/PLAN.md`, `docs/ARCHITECTURE.md` e, para telas, `docs/FEATURES.md` e `docs/UI.md`.
- Fases em ordem, resumo da abordagem antes de cada fase, checkbox marcado no PLAN, Conventional Commits em português, `flutter analyze` sem issues e `flutter test` passando antes de cada commit.
- Feature-first; fluxo `widget → provider (Riverpod) → repository/service → drift | SAF | metadata | AudioHandler`; domínio puro; plataforma atrás de interfaces em `lib/core/`; nada de `Future.delayed` para esperar o player; listas da UI por `watch` do drift; tempos em ms (`int`).
- Identificadores em inglês; textos pt-BR **só** em `lib/app/strings.dart`; cores, fontes e espaçamentos **só** em `lib/app/theme/`.
- Decisão do plano inviável: pare, explique, proponha e registre em "Registro de decisões" do PLAN. Peça antes de adicionar pacotes fora do ARCHITECTURE.
**Decisões tomadas nesta sessão** (todas também no "Registro de decisões" do `docs/PLAN.md`; as anteriores estão lá e em `git show b2a472f:docs/HANDOFF.md`)

| Decisão | Motivo |
|---|---|
| Velocidade: opções fixas 0,8–2× numa folha do Player, gravada em `books.playbackSpeed` (banco v2) | Proposta aceita pelo usuário; mesmo padrão da folha do temporizador |
| Migrações testadas com `drift_schemas/` e auxiliares gerados pelo `drift_dev` | Garante que a biblioteca real do usuário sobe de versão sem perder dados |
| `res/raw/keep.xml` mantém `@drawable/audio_service_*` | Defeito da 1.0.0: o encolhimento de recursos apagava os ícones e a notificação não aparecia no release |
| Capítulos de M4B lidos pelo `metadata_audio` (`includeChapters: true`) e validados por `InternalChapters.spans` | Sem a trilha de capítulos, o pacote infere a escala da lista `chpl` e erra os tempos |
| Ao reimportar, progresso e marcadores vão para o capítulo equivalente do mesmo arquivo (`InternalChapters.relocate`) | Escolha do usuário: não perder a posição em livros já importados |
| `MediaItem.id` é o id do capítulo; o handler usa `ClippingAudioSource` | Capítulos internos dividem o mesmo URI |
| `PlaybackController.beginRescan`/`endRescan` ao reescanear a origem do livro carregado | Visto no aparelho: o `flush` gravava o capítulo antigo por cima do progresso convertido |
| Concluído em `books.completedAt` (banco v3); marca automática no fim do último capítulo tocando; play num concluído parado no fim recomeça e desmarca | Proposta aceita pelo usuário |
| Toque longo abre a folha "Opções do audiobook" (editar, restaurar, concluir) | Inspirada num app que o usuário usa; muda FEATURES §2 |
| Chips da biblioteca numa linha abaixo do título (`Wrap`), com `LibraryChip` | Título + três chips não cabem em 353 px úteis |
| Fases 0–7 arquivadas em `docs/archive/PLAN-v1.md`; roadmap "Evolução (v2)" com Fases 8–13 | Pedido do usuário após a 1.1.0 |
| "Versão minimal, locked ou carplay" vira Android Auto + modo minimal/bloqueado | CarPlay é só iOS |
| Chromecast descartado | Exigiria a permissão de internet, quebrando a promessa de privacidade do README |

## 3. O que já foi feito (cronológico)

1. **Fases 0 a 6 e release 1.0.0:** até `b2a472f`. Detalhes em `git show b2a472f:docs/HANDOFF.md` e em `docs/archive/PLAN-v1.md`.
2. **Fase 7** (branch `fase-7`, cada item aceito no aparelho):
   - `b01ee5a` feat(player): velocidade de reprodução salva por livro. Banco v2, teste de migração v1→v2 contra banco real.
   - `1d06fc3` fix(android): notificação do player no build release (`keep.xml`). O debug não encolhe recursos, por isso a Fase 4 não pegou.
   - `61a0213` feat(import): capítulos internos de M4B. *Fire & Blood* (755 MB): 23 capítulos, 27 leituras SAF, 8,4 MB lidos. O último capítulo se chama "186" no próprio arquivo (chpl e trilha de texto), não é defeito do parser.
   - `dfc364a` fix(player): manter a posição ao reescanear a origem do livro tocando. O teste novo falha sem a correção.
   - `19c9de3` feat(library): marcar livro como concluído e ocultar concluídos. Banco v3; folha de opções, selo, chip, marcação automática e recomeço.
   - `3a15874` chore: versão 1.1.0 (`pubspec` 1.1.0+2; README com as novidades).
3. **Publicação:**
   - `5302f08` merge do PR [thekidisalright/echoes#10](https://github.com/thekidisalright/echoes/pull/10) na `main`, feito pelo usuário.
   - Release **Echoes 1.1.0** (tag `v1.1.0` em `5302f08`), marcada como Latest: anexo `echoes-1.1.0-arm64.apk`, 22 370 928 bytes, SHA-256 `5a0f0ac08494d4664d63fb804edef5d5bdd13d6fb90abd337112c460ad53d6b0`, versionCode 2002, assinado com a chave do usuário (certificado SHA-256 `4481d8d2…b74c`). Instalado por cima no aparelho com `install -r`, sem perder dados. https://github.com/thekidisalright/echoes/releases/tag/v1.1.0
4. **Roadmap** (branch `roadmap-evolucao`):
   - `180a6a4` docs: arquivar as fases 0–7 e planejar a evolução. As 68 tarefas concluídas foram para `docs/archive/PLAN-v1.md` sem edição (conferido por `diff`); o PLAN ganhou "Histórico", "Evolução (v2)" com 20 tarefas em 6 fases e três linhas no registro de decisões; `CLAUDE.md` (Contexto) e FEATURES §9 apontam para o roadmap.
5. **Testes:** de 150 para **209**.
6. **Descartado:**
   - Chromecast (ver decisões).
   - Título e três chips na mesma linha da biblioteca: não cabem a 393 px de largura.
   - Confiar nas marcas `chpl` sem a trilha de capítulos: tempos 6,6% maiores e último capítulo de 5 ms no teste com leitura serial.

## 4. Estado atual

- Branch **`roadmap-evolucao`**, HEAD **`180a6a4`** (anterior ao commit deste handoff), um commit à frente da `main` (`5302f08`, igual a `origin/main`). Os commits do roadmap e deste handoff ficam **locais, sem push**.
- Working tree limpo, a não ser por este handoff.
- `flutter analyze`: **No issues found**. `flutter test`: **209 testes passando** (medidos em `180a6a4`).
- **Banco:** `schemaVersion = 3` (v2 `books.playbackSpeed`, v3 `books.completedAt`). Schemas em `drift_schemas/drift_schema_v{1,2,3}.json`.
- **No aparelho:** release 1.1.0 (versionCode 2002) com a biblioteca real do usuário, já migrada para v3. Abertura a frio de 1 964 a 2 656 ms (`am start -W`).
- **Nada quebrado nem a meio caminho.** Nenhuma fase do roadmap v2 foi começada.

## 5. Próximos passos

1. **Depende do usuário:** push da branch `roadmap-evolucao` e PR para a `main` (ou merge direto, se ele preferir).
2. **Depende do usuário:** apagar a branch `fase-7` (local e remota), já mesclada.
3. **Depende do usuário:** escolher quando começar a **Fase 8 — Configurações e base**. Ao começar:
   1. Crie a branch a partir da `main` (ex.: `git switch -c fase-8`).
   2. Escreva a especificação da fase em `docs/FEATURES.md` §7 (Configurações) e o visual em `docs/UI.md`, e peça aprovação **antes** de codar (regra do roadmap).
   3. Resolva os itens *a decidir* da fase (ver seção 6).
   4. Siga as tarefas na ordem do PLAN e marque cada checkbox.

## 6. Perguntas em aberto

- **Fase 8:** "Reportar um problema" por e-mail ou issue do GitHub? As duas precisam abrir outro app por intent; o pacote provável é `url_launcher` (fora do ARCHITECTURE, precisa de aprovação). Valores do tempo de avançar/voltar (sugestão: 10/15/30/45/60 s) e se ele muda também o rótulo e a ação da notificação.
- **Fase 9:** volume do app (`setVolume`) ou do sistema (pacote novo)? Pular silêncio global ou por livro? Como "repetir livro" convive com a marcação automática de concluído?
- **Fase 10:** onde guardar buscas recentes (tabela nova com migração v4 ou chave em `settings`).
- **Fase 11:** extração de cores da capa própria ou por pacote.
- **Releases futuras:** suba o `version` do `pubspec.yaml` (hoje `1.1.0+2`) e assine com a **mesma** keystore. Decidir se entra também o APK com todas as ABIs (60 MB).
- **O play da notificação não recomeça um livro concluído parado no fim** (vai direto ao handler, sem a regra do `PlaybackController.play`). O usuário foi avisado e aceitou a 7.3 assim.
- **Pendências antigas, sem mudança:** branch remota `player-settings` (manter ou apagar); cache de capa ao reimportar (`FileImage(...).evict()` ou timestamp no nome); textos inventados sem revisão (`sourceUnavailableHint`, `defaultFolderName`, `openBookError`, `editBookError`); "1 capítulos" no singular; duplicatas entre origens; aviso do Kotlin Gradle Plugin.

## 7. Artefatos relevantes

**Documentos**
- `docs/PLAN.md`: roadmap "Evolução (v2)" (Fases 8–13), tabela de toggles por fase e "Registro de decisões".
- `docs/archive/PLAN-v1.md`: checklists completos das Fases 0–7.
- `docs/FEATURES.md`: §2.2 (Opções do audiobook), §3.2 (Velocidade), §9.
- `docs/DATA_MODEL.md`: versões do banco e regras de reimportação (preserva `custom*`, `lastPlayedAt`, `createdAt`, `playbackSpeed`, `completedAt`).

**Arquivos-chave desta sessão**
- Banco: `lib/core/database/{tables,app_database}.dart`, `test/core/database/migration_test.dart`, `test/core/database/generated/`.
- Capítulos internos: `lib/features/import/domain/internal_chapters.dart` (`spans`, `relocate`) e o leitor de metadados em `lib/core/metadata/`.
- Player: `lib/features/player/data/playback_controller.dart` (`play`, `_atEnd`, `_onState`, `beginRescan`, `endRescan`), `echoes_audio_handler.dart` (`ClippingAudioSource`), `presentation/widgets/playback_speed_sheet.dart`.
- Biblioteca: `lib/features/library/presentation/widgets/{book_actions_sheet,library_chip,book_grid_item}.dart`, `LibraryRepository.setCompleted` e `watchLibrary(hideCompleted:)`.
- Android: `android/app/src/main/res/raw/keep.xml`.
- Testes: `test/features/player/data/playback_controller_test.dart` (`_FakePlayer` com `BehaviorSubject`s), `test/features/library/presentation/book_actions_sheet_test.dart`.

**Gerar os schemas do drift ao mudar tabelas**
```bash
dart run drift_dev schema dump lib/core/database/app_database.dart drift_schemas/   # antes (versão antiga) e depois (nova)
dart run drift_dev schema generate drift_schemas/ test/core/database/generated/
```

**Comandos**
```powershell
$env:Path = [Environment]::GetEnvironmentVariable('Path','Machine') + ';' + [Environment]::GetEnvironmentVariable('Path','User')
dart format lib test
flutter analyze
flutter test --timeout 60s
flutter build apk --release --split-per-abi --target-platform android-arm64
flutter build apk --profile --split-per-abi --target-platform android-arm64
$adb = "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe"
& $adb install -r build\app\outputs\flutter-apk\app-arm64-v8a-release.apk
& $adb shell am start -W -n dev.alexandre.echoes/.MainActivity
& $adb shell monkey -p dev.alexandre.echoes.profile -c android.intent.category.LAUNCHER 1
& $adb logcat -d -s flutter:I Choreographer:I
```

**Conferir a assinatura de um APK** (Git Bash)
```bash
BT=$(ls -d "$LOCALAPPDATA"/Android/Sdk/build-tools/* | tail -1)
"$BT/apksigner.bat" verify --print-certs build/app/outputs/flutter-apk/app-arm64-v8a-release.apk | grep "DN:"
```

**Banco de teste com N livros** (profile ou debug; o script está no histórico desta sessão e foi descartado com o scratchpad)
1. `adb exec-out run-as <pacote> cat files/echoes.sqlite > echoes.sqlite` (não existe `-wal` no aparelho depois de `am force-stop`).
2. Em Python: duplicar `books` (id `<id>#seedK`, título com sufixo) e `chapters`, cada cópia com capa própria `covers/<sha>_seedK.jpg`; `pragma wal_checkpoint(truncate)` e `journal_mode=delete`.
3. `adb push` para `/data/local/tmp/`, `chmod 644`, `run-as <pacote> cp ... files/echoes.sqlite` e as cópias de capa via `run-as <pacote> sh < /data/local/tmp/copias.sh`.

**Medir quadros:** registre temporariamente em `main.dart` um `SchedulerBinding.instance.addTimingsCallback` só com `kProfileMode`, logando build/raster máximos e `PaintingBinding.instance.imageCache.currentSizeBytes`. Não commite.
**Publicar uma release** (só com o ok do usuário)
```bash
gh release create vX.Y.Z <apk> --target <commit do merge> --title "Echoes X.Y.Z" --notes-file <notas.md> --latest
gh release view vX.Y.Z --json assets --jq '.assets[] | .name, .size, .digest'   # conferir o SHA-256
```
O nome do anexo segue `echoes-X.Y.Z-arm64.apk`; as notas trazem Novidades, Correções, Instalação e o SHA-256 (ver a 1.1.0).

**Dados no aparelho**
- Release 1.1.0: biblioteca real do usuário (`Download/Audiobooks` em "Cada pasta é um livro" e outras origens).
- `Download/Audiobooks`: *Fire & Blood* (M4B, agora com 23 capítulos internos), *A Guerra dos Tronos* (185 MP3), *Misery* (59 MP3, sem capa; o caractere errado no título vem do próprio arquivo).

## 8. Instruções para a próxima sessão

- **Idioma e tom:** português do Brasil, direto. O usuário prefere resultados medidos (tempos, contagens) a promessas e relata testes no aparelho em tópicos curtos. Ele pede para esperar a confirmação dele antes de começar uma fase: proponha e aguarde.
- **Siga o `CLAUDE.md` à risca.** Commits **sem coautoria**. Antes de commitar, confira o `git status --short` e adicione arquivos por nome (há `android/build/` solto).
- **Peça permissão para:** push, downloads, desinstalar apps no aparelho (apaga a biblioteca), pacotes fora do ARCHITECTURE e mudanças em FEATURES.
- **Armadilhas conhecidas:**
  - **Screenshots com `screencap` capturam o que estiver na tela, inclusive outros apps do usuário.** Abra o Echoes antes (`am start` ou `monkey`) e, se a captura pegar outro app, apague o arquivo sem descrever o conteúdo.
  - **`am start -W` não mostra se o splash apareceu**: só o usuário vê. E o qualificador `values-night` vence `values-v31`; repita os itens de splash em `values-night-v31`.
  - **Git Bash converte `/data/local/tmp` num caminho do Windows** em `adb push`/`adb shell` → use `export MSYS_NO_PATHCONV=1`.
  - **`rm` dentro de `sh -c` é barrado pela checagem de segurança** → use pastas novas no scratchpad em vez de apagar.
  - **O plugin do Flutter cria o buildType `profile` copiando o `debug` antes do nosso bloco e copia o `profile` para os plugins** → mude o `applicationId` do profile só por `androidComponents.onVariants`.
  - **Instalar um APK com assinatura diferente sobre o mesmo pacote falha** (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`) e não estraga nada; desinstalar para resolver apaga os dados.
  - **`AudioPlayer.play()` só termina quando a reprodução para**: nunca dê `await` antes de navegar.
  - **`GestureDetector` vertical em volta de um `Scrollable` perde o arrasto** quando há rolagem.
  - **Fonte de teste (Ahem) é mais larga que a real**: linhas de botões podem transbordar só no teste → use `Flexible` e `maxLines`/ellipsis.
  - **Diretrizes de acessibilidade:** use `expectAccessible(tester)` de `test/support/accessibility.dart` nos testes de tela novos.
  - Os testes de widget **não podem ler `playbackControllerProvider` no `build`**; sobrescreva **todos** os providers de stream da tela com `Stream.value(...)` (inclusive `sleepTimerStateProvider` ou `sleepTimerServiceProvider`); rode `flutter test --timeout 60s`.
  - Serviço com timer em teste: injete `clock` e `createTimer` (ver `_FakeTime` em `sleep_timer_service_test.dart`); em teste de widget, use um timer que nunca dispara para não deixar timer pendente.
  - Notifier do Riverpod 3 não aceita `..state = x` no `overrideWith` → subclasse com `build()`.
  - `package:flutter/material.dart` está obsoleto → `package:material_ui/material_ui.dart`. Ícones do `ionicons` em camelCase.
  - `build_runner` 2.17 ignora `--delete-conflicting-outputs` → `dart run build_runner build`.
  - Python no Windows: arquivos com `\r\n` → preserve o fim de linha ao editar por script; `PYTHONIOENCODING=utf-8` para imprimir acentos.
  - **Caminhos Windows dentro de script Python em heredoc**: em `C:\alex`, o `\a` vira o caractere de campainha e a substituição falha em silêncio (só a checagem `assert` pega). Escreva o script num arquivo `.py` e monte a barra com `chr(92)`.
  - **`gh` fora do PATH do Git Bash** logo após a instalação → `export PATH="$PATH:/c/Program Files/GitHub CLI"`.
  - **Publicar uma release:** confirme o conteúdo com o usuário antes. O certificado de assinatura (nome e cidade do usuário) fica visível no APK; ele aceitou isso na v1.0.0.
  - **O build release encolhe recursos e o debug não**: drawables buscados por nome (`getIdentifier`) somem só no release → mantenha em `res/raw/keep.xml` e teste o release no aparelho antes de publicar.
  - **Imports que colidem em testes:** `package:drift/drift.dart` com `hide isNull`; `just_audio` com `hide PlayerState`; `Tristate` vem de `dart:ui`.
  - **Heredoc no Git Bash com aspas ou `${}` quebra, e um `cat` solto trava o shell** → escreva scripts Python com a ferramenta Write no scratchpad (há um `edits.py` com `edit(path, [(old, new)])` que preserva CRLF; ele some com o scratchpad).
  - **Lint `prefer_initializing_formals`** em campos privados → use `required this._campo` no construtor.
  - **O formatter muda o texto e quebra substituições exatas** → releia o arquivo depois de `dart format` antes de editar de novo.
- **Comportamento do app antigo:** `git show rn-legacy:<caminho>` (ex.: `app/player-screen.tsx`, `contexts/PlayerContext.tsx`) como referência de comportamento, nunca de estrutura.
