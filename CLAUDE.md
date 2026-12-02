# Wartry — instruções para o Claude

App Flutter de loja de roupa (Material Design).

## Comandos
- `flutter pub get` — instalar dependências
- `flutter run` — não executes (fica a correr no terminal do utilizador); valida com `analyze` e `test`
- `flutter analyze` — lint
- `flutter test` — todos os testes
- `flutter test test/cart_test.dart` — um ficheiro; `flutter test --plain-name "nome do teste"` — um teste

## Arquitetura (resumo)
- Serviços atrás de interfaces em `lib/services/`, cada um com versão Firebase e versão local (`LocalAuthService`, `MockProductService`). O `main.dart` escolhe qual usar conforme `firebaseOk`.
- Os serviços são injetados pelos construtores `MyApp` → `HomeScreen` (os testes passam versões falsas).
- `LocalStorage` guarda favoritos e carrinho: `SharedPrefsStorage` na app, `MemoryStorage` nos testes.

## Regras fixas
- Só 3 cores: `AppColors.ameixa`, `AppColors.bege`, `AppColors.oliva`.
- Commit só se o utilizador pedir.
- Não leias nem mostres `android/app/google-services.json`.
- Cofre Obsidian `WarTry/` = memória do projeto. Não movas nem renomeies notas (parte os links); só edita conteúdo ou cria notas novas.
- Notas: wikilinks `[[Nome]]`, frontmatter (`type`, `tags`, `created`, `updated`, `summary`); atualiza `updated` ao editar.

## Arranque da sessão
Lê **só** `WarTry/Próximos passos.md`. O resto lê-se apenas quando for preciso:

| Nota | Lê só quando… |
|---|---|
| `Estrutura do código` | precisares de saber onde está um ficheiro |
| `Decisões` | fores mudar algo já decidido |
| `Paleta de cores` | mexeres em cores/tema |
| `Firebase - Configurar` / `Firestore - Produtos` | mexeres no Firebase |
| `Wartry - Visão geral` | precisares do panorama geral |
| `Histórico` / `Histórico - Arquivo` | o utilizador perguntar o que foi feito |
| `Ideias` | o utilizador pedir ideias novas |

## Poupar contexto
- Um passo de `Próximos passos` por sessão; no fim, sugere `/clear`.
- Ficheiros `.dart` grandes: mede com `wc -l`, procura com Grep e lê só as linhas precisas.
- Não leias `build/`, `.dart_tool/`, `pubspec.lock`, ficheiros gerados nem binários.
- Logs de erro/testes: lê apenas as primeiras 20–30 linhas relevantes.

## "Atualiza o cérebro" (fim do trabalho)
2–5 linhas, só o que mudou:
- `Histórico` — entrada com data (DD/MM/AAAA).
- `Próximos passos` — marca `[x]`, acrescenta tarefas novas (é aqui que vive o estado).
- `Decisões` — uma linha por decisão nova, com o porquê.
- `Estrutura do código` / `Wartry - Visão geral` — só se os ficheiros ou o estado mudarem.