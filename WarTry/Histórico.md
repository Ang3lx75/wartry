---
type: note
tags: [wartry, historico]
created: 2026-11-25
updated: 2026-12-02
summary: Linha do tempo do que já foi feito na Wartry (recentes; antigas no arquivo).
---
# Histórico

Entradas antigas (23/11 a 25/11): [[Histórico - Arquivo]].

### 26/11/2026
- Identificador Android mudado de `com.example.wartry` para **`pt.wartry.app`**; nome da app no telemóvel: "Wartry".
- Adicionados `firebase_core` e `firebase_auth`, o plugin Gradle `google-services` e o **`FirebaseAuthService`** (erros traduzidos para português).
- A app tenta ligar ao Firebase ao arrancar; se não estiver configurado, usa as contas locais.
- APK de teste compilado sem erros; 18 testes passam.
- Projeto Firebase **`wartry-115ea`** criado na consola; `google-services.json` em `android/app/`.
- App compilada com o Firebase e aberta no emulador (Medium Phone API 37): "FirebaseApp initialization successful".
- ✅ **Contas a sério a funcionar**: conta criada na app aparece na consola do Firebase.
- **Carrinho** a funcionar (`cart_service.dart`, `cart_view.dart`): adicionar a partir do detalhe, juntar peças iguais, − / +, remover, total, contador no ícone do saco.
- Corrigidos 2 erros que os testes apanharam: tocar em "Ver carrinho" depois de sair do detalhe fazia a app dar erro; e a mensagem com botão nunca desaparecia (tapava o botão de finalizar). +9 testes (27 no total, todos passam).
- **Produtos no Firestore:** adicionado o pacote `cloud_firestore`, o molde `ProductService` e o `FirestoreProductService`. Se o Firestore falhar, a app mostra os produtos falsos (plano B).
- Em modo debug, se a coleção `products` estiver vazia, a app enche-a com os 8 produtos falsos.
- Enquanto os produtos carregam aparece uma rodinha bege.
- Os testes precisaram de um `pump()` extra; +3 testes do `Product` (30 no total, todos passam). Guia: [[Firestore - Produtos]].

### 27/11/2026
- Criada a base de dados **Firestore** `(default)` na consola (região eur3, modo de teste).
- Resolvido o bloqueio "Waiting for another flutter command to release the startup lock" (processos `dart` presos).
- No Xiaomi, o erro `INSTALL_FAILED_USER_RESTRICTED` resolveu-se ligando **"Instalar via USB"** e **"Depuração USB (Definições de segurança)"** nas Opções de programador.
- 📱 App instalada e aberta no **telemóvel a sério** (Xiaomi), em modo debug — encheu a coleção `products`.
- ✅ Confirmado na consola do Firebase: a coleção `products` tem os **8 produtos**.
- 🔒 **Regras do Firestore publicadas**: `products` só de leitura (ninguém altera pela app); o resto da base de dados fica fechado. Fim do "modo de teste".
- 🗂️ Projeto posto no **Git**: primeiro commit `a613c01` ("Primeiro commit: app Wartry", 165 ficheiros). Antes, verificado que não há ficheiros secretos (chaves, `.env`, `local.properties`).
- ☁️ Projeto publicado no **GitHub** com o GitHub Desktop: repositório privado `Ang3lx75/wartry`. Confirmado que o `main` do computador e o do GitHub estão iguais.

### 30/11/2026
- 🧠 **Poupança de contexto**: `CLAUDE.md` enxuto com índice de notas; no arranque lê-se só [[Próximos passos]]; entradas antigas do Histórico movidas para [[Histórico - Arquivo]]; `.claude/settings.json` bloqueia leitura de `build/`, `.dart_tool/`, `pubspec.lock`, etc.

### 01/12/2026
- 💾 **Guardar ao sair da app**: o `HomeScreen` passa a ouvir o ciclo de vida (`WidgetsBindingObserver`) e grava favoritos e carrinho quando a app vai para segundo plano, fica inativa ou fecha. Não grava enquanto os dados ainda estão a carregar, para não apagar o que estava guardado.
- +1 teste ("Ao sair da app volta a gravar os favoritos"); 33 testes passam e o `flutter analyze` está limpo.

### 02/12/2026
- 🧠 **Gestão de estado com Riverpod** (`flutter_riverpod`): novo `lib/state/providers.dart` com serviços, dados da loja, favoritos, carrinho e separador aberto. O `MyApp` embrulha tudo num `ProviderScope`; `HomeScreen` e detalhe do produto leem os providers (o detalhe já não recebe callbacks).
- Novo `test/state_test.dart` (+4 testes); 37 testes passam e o `flutter analyze` está limpo.
- 🔑 **"Esqueci-me da palavra-passe"**: link no ecrã Entrar → novo `ForgotPasswordScreen` (traz o email já escrito). `AuthService.sendPasswordReset`; no Firebase usa `sendPasswordResetEmail` (email em português). +2 testes; 39 passam.

- 🔒 **Regras do Firestore para dados do utilizador** em `firestore.rules`: `users/{uid}/**` só o dono; `orders` o dono cria e lê, ninguém altera/apaga. Ainda não publicadas (as coleções não existem). Ver [[Firestore - Produtos]].

- ☁️ **Favoritos e carrinho na nuvem**: com sessão iniciada vão para `users/{uid}/favorites` e `users/{uid}/cart` (`FirestoreStorage`, grava só diferenças). Ao entrar, o que havia sem sessão junta-se à conta e o telemóvel fica limpo; ao sair, fica vazio. `AppUser` ganhou `id`. +2 testes; 41 passam.

- 🔒 Publicadas na consola as regras novas do `firestore.rules` (`users/{uid}` só o dono; `orders` criar/ler pelo dono).

- 📦 **Encomendas**: "Finalizar compra" abre o `CheckoutScreen` (morada, código postal 1234-567, telemóvel, pagamento na entrega, resumo) → grava em `orders` (`FirestoreOrderService`; `LocalOrderService` nos testes) → ecrã "Encomenda feita!" e carrinho vazio. Perfil → "As minhas encomendas" (`OrdersScreen`). Regra `orders` passa a exigir `status == pendente` ao criar (falta publicar). +5 testes; 46 passam.

> Reconstruído a partir dos ficheiros do projeto — se faltar algo, acrescenta.

Ver também: [[Próximos passos]], [[Decisões]]
