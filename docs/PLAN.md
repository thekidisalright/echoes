# Plano de execução — Echoes em Flutter

Plano de trabalho do Echoes. Execute as fases **em ordem**; cada uma termina com critérios de aceite verificáveis.
Marque `[x]` ao concluir cada tarefa e faça commit ao final de cada grupo coeso.

## Decisões fechadas

| # | Decisão | Escolha |
|---|---|---|
| 1 | Gerenciamento de estado | **Riverpod** |
| 2 | Dados da versão React Native | **Não migrar** — começar com biblioteca vazia |
| 3 | Repositório | **Mesmo repositório**; a reescrita foi para a `main` (PR #9) e o app antigo fica na tag `rn-legacy` como referência de comportamento |
| 4 | Identidade visual | **Manter** (ver `docs/UI.md`) |
| 5 | Plataforma | Somente Android |
| 6 | `applicationId` | `dev.alexandre.echoes` (novo; o app antigo pode ser desinstalado) |

---

## Histórico

As fases da reescrita estão concluídas e arquivadas, com os checklists completos, em [`docs/archive/PLAN-v1.md`](archive/PLAN-v1.md).

| Fase | Entrega | Release |
|---|---|---|
| 0 | Preparação e spike de risco (SAF, metadados, áudio por `content://`) | — |
| 1–4 | Fundação, banco, importação e motor de áudio | — |
| 5–6 | Telas, timer de sono, marcadores e acabamento (paridade com o app antigo) | 1.0.0 |
| 7 | Velocidade por livro, capítulos internos de M4B, livros concluídos | 1.1.0 |

---

## Evolução (v2)

Funcionalidades novas, agrupadas em fases sugeridas. A ordem segue a dependência: primeiro a base de Configurações, porque quase tudo ganha um toggle.

**Regras para todas as fases:**
- Antes de começar uma fase, especificar o comportamento em `docs/FEATURES.md` (e o visual em `docs/UI.md`) e pegar a aprovação do usuário.
- Toda funcionalidade opcional tem um toggle em Configurações, salvo em `settings`.
- Pacote novo só com aprovação, registrado em `docs/ARCHITECTURE.md`.
- Itens marcados *a decidir* têm uma pergunta em aberto que precisa de resposta antes de implementar.

### Fase 8 — Configurações e base
- [ ] Configurações reorganizada em seções (Reprodução, Interface, Armazenamento, Sobre); toggles na tabela chave/valor `settings`, sem migração.
- [ ] Tempo de avançar/voltar configurável (ex.: 10, 15, 30, 45, 60 s) no Player e na notificação. Hoje é fixo em 15 s.
- [ ] Vibração (haptic feedback) nos botões e gestos, com toggle.
- [ ] Controle de armazenamento: espaço usado por capas e banco; limpar capas não usadas (reaproveitar `CoverStore.deleteOrphans`).
- [ ] "Sobre o app": versão (`AppInfo`), licenças e link do projeto.
- [ ] "Reportar um problema": abre e-mail ou issue do GitHub já com a versão do app e do Android, por intent externo, sem permissão de internet. *A decidir: e-mail ou GitHub; provável pacote novo `url_launcher`.*

### Fase 9 — Player: áudio
- [ ] Controle de volume no Player, com toggle. *A decidir: volume do app (`setVolume` do just_audio) ou do sistema (pacote novo).*
- [ ] Pular silêncio, opcional (`setSkipSilenceEnabled` do just_audio no Android). *A decidir: global ou por livro.*
- [ ] Repetir: desligado, capítulo ou livro (`setLoopMode`). *A decidir: como convive com a marcação automática de concluído.*
- [ ] Controle pelo fone: clique duplo e triplo mapeados para avançar/voltar, configurável. Hoje só play/pause.

### Fase 10 — Busca
- [ ] A busca sai da biblioteca e vira um botão no cabeçalho, ao lado de Gerenciar e Configurações, abrindo uma tela própria (`/search`).
- [ ] Sugestões: buscas recentes, autores e livros recentes. *Buscas recentes provavelmente pedem tabela nova (migração).*
- [ ] Filtros: em andamento, não iniciados, concluídos, autor, origem.

### Fase 11 — Gestos, movimento e visual
- [ ] Gestos interativos, com toggle: arrastar o MiniPlayer para cima abre o Player acompanhando o dedo; toque duplo na capa faz play/pause; arrastar para cima no Player mostra os capítulos.
- [ ] Animações de empilhamento/gaveta (a biblioteca recua por baixo do Player), com toggle e respeitando o "remover animações" do Android.
- [ ] Fundo do Player com gradiente animado a partir das cores da capa (inspirado no Apple Music), com toggle. *A decidir: extração de cor própria ou por pacote.*

### Fase 12 — Estatísticas
- [ ] Sessões de escuta gravadas (livro, início, fim, tempo ouvido, velocidade), com migração.
- [ ] Tela de estatísticas: tempo total, por dia e semana, sequência de dias, por livro e livros concluídos.

### Fase 13 — Modos e integrações
- [ ] Modo minimal/bloqueado no Player: interface reduzida que ignora toques acidentais e destrava por um gesto.
- [ ] Android Auto: biblioteca navegável e controles no carro, via `MediaBrowserService` do audio_service.

### Toggles em Configurações

Cada toggle entra junto com a funcionalidade dele.

| Opção | Fase |
|---|---|
| Tempo de avançar/voltar | 8 |
| Vibração | 8 |
| Armazenamento | 8 |
| Sobre o app | 8 |
| Reportar um problema | 8 |
| Controle de volume | 9 |
| Gestos | 11 |
| Fundo do Player | 11 |
| Animações | 11 |

### Descartado
- **Chromecast:** exigiria a permissão de internet e um servidor HTTP local para servir os `content://`, quebrando a promessa de privacidade do README. Ver o "Registro de decisões".

---

## Registro de decisões

Anote aqui toda decisão tomada durante a implementação que mude ou detalhe este plano.

| Data | Fase | Decisão | Motivo |
|---|---|---|---|
| 2026-11-15 | — | Plano inicial aprovado | — |
| 2026-11-15 | 0.1 | Alterações locais não commitadas do app RN foram commitadas na `main` (3ed97c2) antes de criar a branch | Manter a `main` como referência completa do comportamento antigo |
| 2026-11-15 | 0.1 | Material importado de `package:material_ui` (não mais `package:flutter/material.dart`) | No Flutter 3.50 o Material saiu do SDK; o import antigo é obsoleto e o template já usa `material_ui` |
| 2026-11-15 | 0 | Listagem de pastas e leitura de trechos de arquivo via **canal nativo próprio** (`SafChannel.kt`, canal `dev.alexandre.echoes/saf`: `listTree`, `readRange`); `docman` fica só para seletor e permissões persistidas | `docman.listDocuments` faz ~8 consultas ao ContentResolver por arquivo: 244 arquivos em 28 s. O canal faz 1 consulta por pasta: 0,4–0,9 s. O `readAsBytes` do docman usa `skip` e não para de ler ao cancelar |
| 2026-11-15 | 0 | `metadata_audio` lido por um **tokenizer esparso** (`SparseTokenizer`, que estende `HttpBasedTokenizer`): 128 KB iniciais + 8 KB finais via `readRange`, `prefetchRange` atendido sob demanda e nova tentativa sempre que faltar um trecho. Código de referência no commit `3ff39c8` (`lib/spike/saf_metadata.dart`) | O pacote não aceita `content://` e o `Tokenizer` dele é síncrono. Estender `HttpBasedTokenizer` faz o parser MP4 pedir o `moov` inteiro (8 MB no M4B testado); sem isso ele engolia a falta de bytes e devolvia tags vazias. Resultado: 245 arquivos, 0 falhas, 40 MB lidos, 12 s |
| 2026-11-15 | 0 | Risco anotado: `docman` aplica o Kotlin Gradle Plugin no formato antigo | O Flutter avisa que versões futuras vão recusar o build. Como o uso agora é pequeno (seletor + permissões), dá para trocar por código no próprio `SafChannel` se for preciso |
| 2026-11-16 | 1 | `cupertino_icons` removido; tokens de espaçamento e raios em `lib/app/theme/spacing.dart`; cores derivadas (`miniPlayerBorder`, `shadow`) viraram tokens | Só Android; nenhum valor visual solto em widget, conforme o CLAUDE.md |
| 2026-11-16 | 1 | Cormorant Garamond empacotada como **fonte variável** (`CormorantGaramond-VariableFont_wght.ttf`), com o peso aplicado via `FontVariation.weight` | Arquivo fornecido pelo usuário; um único `.ttf` cobre 400/500/700 |
| 2026-11-16 | 1 | Splash e janela com fundo `#171614` (sem imagem); ícone e splash gerados à mão, sem `flutter_launcher_icons`/`flutter_native_splash` | Decisão do usuário. Os PNGs de `assets/images/` são os placeholders do template do Expo, por isso não foram usados |
| 2026-11-16 | 1 | Ícone próprio desenhado em vetor (`drawable/ic_launcher_foreground.xml` e `ic_launcher_monochrome.xml`: ponto e três anéis de eco em `accent` sobre `background`), adaptativo com variante monocromática; PNGs legados (API 24–25) gerados com o mesmo desenho | Os PNGs de `assets/images/` eram placeholders do Expo; o usuário pediu um ícone vetorial |
| 2026-11-16 | 2 | Busca da biblioteca feita em Dart (`toLowerCase` + `contains` sobre título e autor exibidos), não com `LIKE` | O `LIKE`/`lower()` do SQLite só ignoram maiúsculas em ASCII ("É" ≠ "é"); a ordenação por título já é em Dart, e o app antigo filtrava assim |
| 2026-11-16 | 2 | Na reimportação, marcadores que apontam para um capítulo removido são apagados | O DATA_MODEL não define o caso; um marcador de capítulo inexistente não tem para onde levar |
| 2026-11-16 | 2 | Capas órfãs são limpas por `CoverStore.deleteOrphans(LibraryRepository.coverPathsInUse())`, chamado pelo `ImportService` (Fase 3) depois de salvar ou remover origem | Um único caminho cobre remoção de origem, livros sumidos no reescaneamento e troca de extensão da capa |
| 2026-11-16 | 2 | `LibraryRepository` ganhou `getSource`, `setSourceAvailability` e `chapterUrisOutside` (para o `skipUris`); `ProgressRepository` fica em `features/player/data/` e ignora livro inexistente em vez de falhar | Necessários para `rescan`, `refreshAvailability` e a regra de duplicatas da Fase 3; o player pode salvar progresso logo após a origem ser removida |
| 2026-11-16 | 2 | `app_database.g.dart` é versionado | Build e testes funcionam sem rodar o `build_runner`; ele continua sendo regenerado após mudar tabelas |
| 2026-11-16 | 3 | O URI da pasta escolhida é convertido para o formato de árvore (`treeUriOf`: `…/tree/X/document/X` → `…/tree/X`) antes de virar id da origem | O docman devolve a pasta no formato de documento, mas a permissão persistida fica no formato de árvore; sem a conversão, "Atualizar" achava que a permissão tinha expirado (visto no aparelho) |
| 2026-11-16 | 3 | Modo "pasta inteira": faixas ordenadas por pasta (ordem natural do caminho) e depois pela regra de faixas; imagens de todas as pastas da árvore valem como capa | O app antigo ordenava só pelo nome do arquivo (intercalava `CD1/01` e `CD2/01`) e descartava as imagens nesse modo |
| 2026-11-16 | 3 | O `LibraryScanner` não grava capas: devolve uma candidata (imagem da pasta ou capa embutida) e o `ImportService` a grava com o `CoverStore`; capa embutida só é pedida ao leitor enquanto nenhuma foi achada e não há imagem preferida na pasta | Mantém o scanner puro e testável, e evita extrair a capa de cada arquivo |
| 2026-11-16 | 3 | Progresso da importação por callback (`onProgress`), não por stream; o `ImportController` (Riverpod) o converte em estado | Uma importação por vez, sem assinatura para gerenciar; os testes ficam diretos |
| 2026-11-16 | 3 | Pasta nova sem áudio novo não é salva e a permissão é liberada; arquivos soltos repetidos não têm a permissão liberada (ela ainda serve à origem antiga) | Não deixar origens vazias nem permissões órfãs, sem quebrar origens existentes |
| 2026-11-16 | 3 | `StorageGateway` ficou com `pickDirectory`, `pickAudioFiles`, `listTree`, `readRange`, `persistedUris` e `releasePermission` (em vez de `openRead`/`hasPermission`) | O leitor de metadados precisa de leitura por trecho, e a checagem de disponibilidade compara todas as origens com uma única listagem de permissões |
| 2026-11-16 | 4 | `ProgressSaver` guiado pelas atualizações do player: grava quando a posição anda 10 s desde a última gravação, ao pausar, ao trocar de capítulo e em `flush()`; sem `Timer` periódico. O primeiro estado de cada livro é só referência | Testável com um stream fake e sem gravações redundantes; cumpre as mesmas regras do ARCHITECTURE |
| 2026-11-16 | 4 | Regras de navegação (3 s, saltos de 15 s, próximo no último) são funções puras em `player/domain/skip_rules.dart` e testadas como tal; o `EchoesAudioHandler` só as aplica ao just_audio e foi validado no aparelho | Evita abstrair o just_audio só para testes; a lógica que pode errar fica coberta |
| 2026-11-16 | 4 | Enquanto um livro novo carrega, o `PlaybackController` suprime estado e snapshots | Os streams do just_audio misturam o livro anterior com o novo no meio da troca; sem isso o saver gravaria o capítulo errado |
| 2026-11-16 | 4 | `lastPlayedAt` é atualizado ao abrir com `autoplay` e a cada gravação de progresso; abrir sem tocar (início do app) não mexe | A reabertura automática não deve reordenar "Recentes" |
| 2026-11-16 | 4 | Notificação usa `drawable/ic_launcher_monochrome` como ícone pequeno (mantido no release por `res/raw/keep.xml`); fechar pelo multitarefa salva e encerra o serviço só se estiver pausado | Ícone do próprio app; continuar tocando ao remover do multitarefa é o comportamento esperado de player |
| 2026-11-16 | 4 | Teste de navegação substitui os providers de lista por streams fixos | Streams do drift não terminam dentro do `FakeAsync` dos testes de widget e o `pumpAndSettle` trava (até o timeout de 10 min) |
| 2026-11-16 | 5 | Falhas de importação viram alerta no `EchoesApp` (navigator raiz), não na tela de Gerenciar | A importação pode terminar depois de o usuário sair da tela; os resultados ("nada novo" etc.) continuam com quem chamou |
| 2026-11-16 | 5 | Remover origem: o `ImportController` chama `PlaybackController.close()` antes, se o livro carregado é dela | O MiniPlayer some e o progresso é salvo antes de a origem ser apagada |
| 2026-11-16 | 5 | Livro com origem indisponível leva a Gerenciar com `ManageLibraryArgs(notice)` na rota | FEATURES §2 pede "uma mensagem para atualizar a pasta" |
| 2026-11-16 | 5 | Tocar num livro abre **sem tocar** (`autoplay: false`) e mostra o Player | Paridade com o app antigo (`openBook(book, false)` em `BookItem`/`ContinueListeningItem`) |
| 2026-11-16 | 5 | Botão de Temporizador do Player fica para a Fase 6, junto com o `SleepTimerService`; Marcador e Capítulos já entram na 5.4 | Não exibir botão sem função |
| 2026-11-16 | 5 | Rota do Player não opaca e arrasto com `Transform` próprio; ao soltar além de 120 px (ou > 900 px/s) faz `pop` e a transição de saída continua do ponto do dedo | A biblioteca aparece por baixo durante o gesto, sem animação extra |
| 2026-11-16 | 5 | Novo token `AppColors.danger` (`#8C3F35`) para o botão "Remover"; escala de espaçamento (`xs`…`xxl`) e tamanhos de ícone em `AppSpacing` | O UI.md não definia cor destrutiva; nenhum valor solto em widget |
| 2026-11-16 | 5 | `image_picker` atrás de `ImageGateway` e versão via `package_info_plus` atrás de `AppInfo` (`lib/core/`) | Regra 4 do CLAUDE.md; `package_info_plus` aprovado pelo usuário |
| 2026-11-16 | 5 | Edição de livro passa por `BookEditor` (data); o `PlaybackController.refreshBook` atualiza título/capa do livro carregado e a notificação sem recarregar o áudio | Widget não fala com `CoverStore`/banco; o Player não fica com dados velhos |
| 2026-11-16 | 5 | Texto de biblioteca vazia trocado pelo do app antigo ("Toque em Gerenciar biblioteca para adicionar uma pasta ou arquivos.") e o botão leva a Gerenciar; "Tente outro título ou autor." na busca vazia | Textos reais do app antigo em vez de inventados |
| 2026-11-16 | 5 | `EchoesAudioHandler.play()` dispara `AudioPlayer.play()` sem aguardar | O `Future` do just_audio só termina quando a reprodução para; a tela de capítulos nunca voltava ao Player |
| 2026-11-16 | 5 | O Player também fecha pelo overscroll no topo do `SingleChildScrollView` (o `GestureDetector` continua valendo quando nada rola) | Com conteúdo mais alto que a tela, o `Scrollable` ganhava o arrasto vertical |
| 2026-11-16 | 5 | Origem de arquivos soltos aparece em Gerenciar com o título atual do livro (`watchSources`); "Arquivos selecionados" fica como reserva | Escolha do usuário (opção a): as origens de arquivos não se distinguiam. Muda FEATURES §1.2 |
| 2026-11-16 | 6 | Splash: medir a abertura no build release antes de decidir | Escolha do usuário; o debug (10,7 s) inclui JIT e não é representativo |
| 2026-11-16 | 6 | `SleepTimerService` usa um `Timer` de relógio (até a troca do minuto exibido ou o disparo), com relógio e fábrica de timer injetáveis; fim do capítulo pausa quando o índice do capítulo muda (paridade: o capítulo seguinte chega a começar); abrir outro livro ou fechar o livro cancela | A regra 5 proíbe timers para esperar o player, não para medir tempo de relógio; testável sem `fake_async` |
| 2026-11-16 | 6 | Player cabe numa tela sem rolar: a capa ocupa o espaço que sobrar (até o tamanho de antes); abaixo de 600 px de altura × escala da fonte, volta a rolar | No aparelho, a linha "Cancelar temporizador" ficava fora da tela |
| 2026-11-16 | 6 | "Cancelar temporizador" sai do Player e vira "Desligar temporizador" dentro da folha, só com timer ativo | Escolha do usuário; muda FEATURES §3 |
| 2026-11-16 | 6 | Tela de capítulos com abas "CAPÍTULOS" / "MARCADORES (n)" em vez de duas seções numa lista | Escolha do usuário: com muitos capítulos, os marcadores ficavam no fim de uma lista enorme. Muda FEATURES §5 |
| 2026-11-16 | 6 | Release assinado por `android/key.properties` (fora do git; sem ele, cai na chave de debug com aviso); debug ganha `applicationIdSuffix = ".debug"` | Debug e release convivem no aparelho; trocar de um para o outro não exige desinstalar e perder a biblioteca |
| 2026-11-16 | 6 | Importação continua na thread principal, sem isolate | Release medido: 245 arquivos (3 livros) em 13,6 s, sem nenhum "Skipped frames" do processo do app; o tempo é E/S do SAF |
| 2026-11-16 | 6 | Splash do Android 12+ com o ícone (`windowSplashScreenAnimatedIcon` = `ic_launcher_foreground`) sobre `#171614`, também em `values-night-v31` — substitui a decisão da Fase 1 de janela sem imagem | Escolha do usuário após medir o release (abertura a frio 1,2–2,3 s); o qualificador `night` vencia o `v31` e escondia os itens de splash |
| 2026-11-16 | 6 | Capas da grade decodificadas a no máximo 2× (`BookGridItem.coverPixelRatio`); Player e demais telas seguem a densidade do aparelho | Build profile com 250 livros, em pé: quadros > 16 ms caíram de 5,7% (127/2 233) para 2,0% (41/2 064); a 2,75× as capas estouravam o cache de 100 MB e eram decodificadas de novo ao rolar |
| 2026-11-16 | 6 | Build profile vira `dev.alexandre.echoes.profile` via `androidComponents.onVariants` | Medir com AOT sem apagar o release; `applicationIdSuffix` no buildType `profile` vaza para os módulos dos plugins e quebra o build |
| 2026-11-16 | — | Depois do aceite da Fase 6, a `flutter-rewrite` vai para a `main` por pull request; o app RN fica preservado na tag `rn-legacy` (`6b13daf`), que substitui `main:` como referência de comportamento | Pedido do usuário: paridade concluída antes da Fase 7 |
| 2026-11-16 | — | README reescrito para quem usa o app; distribuição pelo GitHub Releases (release `v1.0.0`, APK arm64 assinado); Fase 7 adiada | Escolha do usuário: o README era técnico e desatualizado; publicar a paridade antes dos extras |
| 2026-11-28 | 7 | Velocidade: opções fixas 0,8 / 1 / 1,25 / 1,5 / 1,75 / 2× numa folha aberta por um botão novo na linha de ações do Player (FEATURES §3.2); aplicada no `load` do handler e gravada em `books.playbackSpeed` | Proposta aceita pelo usuário; mesmo padrão da folha do temporizador |
| 2026-11-28 | 7 | Migrações testadas com `drift_schemas/` e auxiliares gerados pelo `drift_dev` (já era dependência), contra um banco v1 real | Garante que a biblioteca do usuário (v1 no aparelho) sobe para v2 sem perder dados |
| 2026-11-28 | — | `res/raw/keep.xml` mantém também `@drawable/audio_service_*` no release | Defeito da v1.0.0: o encolhimento de recursos apagava os ícones que o audio_service busca por nome; no Android 13+ voltar/avançar 15 s viram ações personalizadas e o `setState` do plugin lançava `IllegalArgumentException`, deixando a sessão em `NONE` e sem notificação. O debug não encolhe recursos, por isso a Fase 4 não pegou |
| 2026-11-28 | 7 | Capítulos internos lidos pelo próprio `metadata_audio` (`includeChapters: true`), sem pacote novo. *Fire & Blood* (755 MB): 23 capítulos, 27 leituras SAF e 8,4 MB lidos no PC — o `moov` de 8 MB já era lido; os títulos somam ~1,2 KB | O parser busca os títulos na trilha de capítulos com `prefetchRange` em paralelo (4 por vez); a leitura via SAF abre um fluxo por pedido e aceita isso |
| 2026-11-28 | 7 | Marcas só viram capítulos se forem coerentes (`InternalChapters.spans`: ≥ 2, crescentes, dentro da duração, ≥ 1 s cada); senão o arquivo fica inteiro | Sem a trilha de capítulos, o pacote usa a lista Nero (`chpl`) e *infere* a escala esticando o último capítulo até o fim do arquivo (só acerta se ele começar a < 2% do fim). No teste com leitura serial isso deu tempos 6,6% maiores e um último capítulo de 5 ms; a validação recusa esse caso |
| 2026-11-28 | 7 | Ao reimportar, progresso e marcadores de um capítulo que some são levados ao capítulo do mesmo arquivo que contém o mesmo instante (`InternalChapters.relocate`), antes de apagar os capítulos antigos | Escolha do usuário: não perder a posição em livros já importados como arquivo único |
| 2026-11-28 | 7 | `MediaItem.id` passou a ser o id do capítulo; URI e trecho vão em `extras` e o handler usa `ClippingAudioSource` | Capítulos internos dividem o mesmo URI; a posição continua relativa ao capítulo, então progresso e marcadores não mudam de formato |
| 2026-11-28 | 7 | Reescanear a origem do livro carregado: `PlaybackController.beginRescan` grava o progresso e suspende as gravações; `endRescan` leva a posição atual ao capítulo equivalente, grava e recarrega o livro (tocando se tocava); com capítulos iguais só atualiza os textos | Visto no aparelho: o player seguia com o capítulo antigo (o arquivo inteiro) e, ao trocar de livro, o `flush` gravava esse capítulo por cima do progresso convertido; ao reabrir, o capítulo não existia e o livro voltava ao capítulo 1, posição 0 |
| 2026-11-28 | 7 | Concluído em `books.completedAt` (v3); marca automática quando o último capítulo termina **tocando** (`ProcessingState.completed` no estado do controller); tocar um livro concluído parado no fim recomeça do capítulo 1, posição 0, e desmarca; concluídos saem de "Continue ouvindo" | Proposta aceita pelo usuário; a data permite ordenar ou exibir depois sem nova migração |
| 2026-11-28 | 7 | Toque longo na grade abre a folha "Opções do audiobook" (editar, restaurar, marcar como concluído), no lugar do diálogo de edição direto; sem "Excluir livro" | Inspirada no app que o usuário usa; muda FEATURES §2 (aprovado) |
| 2026-11-28 | 7 | Chips da biblioteca descem para uma linha abaixo do título "Biblioteca" (`Wrap`), com "Ocultar concluídos" ao lado de "Recentes" / "Título"; chip extraído para `LibraryChip` | Título e três chips não cabem numa linha de 353 px úteis (aparelho de 393 px) |
| 2026-11-28 | — | Fases 0–7 arquivadas em `docs/archive/PLAN-v1.md`; o PLAN passa a ter o roadmap "Evolução (v2)" (Fases 8–13) | Pedido do usuário após a 1.1.0: deixar as fases prontas para trás e planejar a evolução do app |
| 2026-11-28 | — | "Versão minimal, locked ou carplay" vira Android Auto + modo minimal/bloqueado no Player | CarPlay é só iOS e o Echoes é só Android; escolha do usuário |
| 2026-11-28 | — | Chromecast descartado | Exigiria a permissão de internet e um servidor HTTP local para os `content://`, quebrando a promessa do README de não pedir internet; escolha do usuário |
