---
type: note
tags: [wartry, historico]
created: 2026-11-25
updated: 2026-12-06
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

- 📦 **Encomendas**: "Finalizar compra" abre o `CheckoutScreen` (morada, código postal 1234-567, telemóvel, pagamento na entrega, resumo) → grava em `orders` (`FirestoreOrderService`; `LocalOrderService` nos testes) → ecrã "Encomenda feita!" e carrinho vazio. Perfil → "As minhas encomendas" (`OrdersScreen`). Regra `orders` passa a exigir `status == pendente` ao criar (publicada). +5 testes; 46 passam.

- ↕️ **Ordenação** no Início: botão ao lado da pesquisa (Recomendados / Preço mais baixo / mais alto / Novidades), fica oliva quando ativo. `Product` ganhou `createdAt` (opcional) e `sortProducts()`; os produtos falsos têm datas de novembro. +5 testes; 51 passam.

- 🌐 **Versão web publicada** em https://wartry-115ea.web.app (Firebase Hosting). App web registada com `flutterfire configure` → `lib/firebase_options.dart`; `main.dart` usa essas chaves só na web. `firebase.json` + `.firebaserc` para o Hosting. Grelha passa a ter mais colunas em ecrãs largos. Título "Wartry" e cor ameixa em `web/`.
- 🎨 **Ícone e ecrã de arranque**: logótipo "W" bege com traço oliva sobre ameixa (`assets/icon/`, `assets/splash/`, desenhado por script). Gerados com `flutter_launcher_icons` e `flutter_native_splash` para Android (adaptativo + Android 12), iOS, web e Windows. `description` do pubspec corrigida. 51 testes passam.
### 04/12/2026
- 🌐 Site republicado (`flutter build web` + `firebase.cmd deploy --only hosting`) com o ícone e o ecrã de arranque novos.
- ✨ **Animações**: novo `lib/widgets/animations.dart` (`PressScale` encolhe ao carregar, `PopOnChange` faz saltar, `FadeSlideIn` entrada a subir). Cartões entram um a um e a imagem voa até ao detalhe (Hero); o coração e o contador do saco saltam; os separadores e os ecrãs entram a deslizar; os botões principais e os chips encolhem ao toque. Respeita "remover animações" do sistema. 51 testes passam.
- 🌐 Site republicado com as animações.
- ✅ **Testado no Xiaomi**: encomenda em `orders`, favoritos e carrinho na nuvem, email de recuperação, ícone, splash e animações. Tudo funcionou.
- 🚚 **Estado das encomendas**: ecrã "Gerir encomendas" (só para administradores, `admins/{uid}` no Firestore) com filtros por estado e botões Marcar como enviada / entregue / Cancelar (com confirmação). `OrderStatus.nextSteps`, `OrderService.isAdmin/fetchAllOrders/updateStatus`; ícone do estado em "As minhas encomendas"; `firestore.rules` atualizadas. +6 testes; 57 passam.
- 🌐 Site republicado com "Gerir encomendas".
- 📧 **Lembrar o email**: ao entrar, o email fica guardado no aparelho (`LocalStorage.saveLastEmail`, chave `last_email`); "Entrar" abre com ele escrito. Campos de login/registo com `autofillHints` dentro de um `AutofillGroup` (o telemóvel/navegador sugere e guarda email e palavra-passe). +1 teste; 58 passam.
- 🌐 Site republicado com o email lembrado e o preenchimento automático.
- ✅ Regras publicadas, documento `admins/{uid}` criado e botão "Gerir encomendas" confirmado no iPhone (o Safari mostrava a versão antiga em cache; resolveu-se a recarregar).
- ✅ Gestão de encomendas testada no site: encomenda marcada como enviada e o cliente vê o estado novo.
- ❌ **Cliente cancela a própria encomenda** enquanto está pendente: botão "Cancelar encomenda" (com confirmação) no cartão aberto em "As minhas encomendas". `OrderService.cancelOrder`, `OrderStatus.customerCanCancel`, `firestore.rules` (o dono só pode pendente → cancelada). Novo `test/cancel_order_test.dart`; 62 testes passam.
- 🌐 Regras publicadas na consola e site republicado com "Cancelar encomenda".

### 04/12/2026 (pagamentos)
- 💳 **Pagamentos online com Stripe** (modo de teste): Cloud Functions `createCheckoutSession` e `stripeWebhook` em `functions/`; `PaymentService` (`StripePaymentService` / `LocalPaymentService`); checkout com escolha "na entrega" ou "cartão ou MB WAY"; campo `paid` nas encomendas; botão "Pagar agora". Regras: `paid` só pelo servidor. Novo `test/payment_test.dart`; 68 testes passam. 
- 🔁 O Blaze pedia **pré-pagamento de 30 €** → servidor passou das Cloud Functions para o **Netlify** (grátis): `payments/` com `/api/checkout` e `/api/stripe-webhook`; a app chama-o por HTTP com o token do Firebase (`http` em vez de `cloud_functions`). 70 testes passam. Servidor publicado em `wartry-pagamentos.netlify.app` (foi preciso pôr o site **público** e fixar `jwks-rsa` 3.2.2), webhook do Stripe criado, regras publicadas pelo terminal e site republicado. ✅ Pagamento de teste com o cartão 4242 no site: a encomenda ficou "Paga".
- 💾 Commit `0719244` com todo o trabalho que estava por guardar (pagamentos, gerir/cancelar encomendas, animações, ícone e splash) e **push** para o GitHub.
- ✅ Testados no site/telemóvel: cancelar encomenda como cliente, lembrar o email, e o fluxo completo (conta, favoritos, carrinho, encomenda) no PC e no iPhone. Ver [[Pagamentos - Stripe]].

- 🤝 **Conta de parceiro** (1.º passo): `isPartner` no `ProductService` (`partners/{uid}`), `isPartnerProvider`, "Área do parceiro" → "Os meus produtos" no Perfil (`partner_screen.dart`, ainda vazio), regra de `partners` em `firestore.rules`. Decidido: o parceiro também compra; os 8 produtos ficam do administrador. Novo `test/partner_test.dart`; 73 testes passam. Regras publicadas e site republicado.

- 🤝 **Comprador ou Parceiro ao criar conta**: `PartnerService` próprio (`partners/{uid}` com `status` pendente/aprovado; sem `status` = aprovado), aviso "à espera de aprovação" no Perfil, ecrã "Aprovar parceiros" para o administrador, regras novas de `partners`. 78 testes passam. Regras publicadas e site republicado.

- 💤 **Contas de parceiro desligadas** com o interruptor `kPartnersEnabled` (`lib/state/providers.dart`): sem escolha ao criar conta nem áreas de parceiro no Perfil; o código fica para voltar. Próximo: "Gerir produtos" pelo administrador. 80 testes passam. Site republicado.
- 🛍️ **"Gerir produtos"** no Perfil (só administrador, `admin_products_screen.dart`): lista com interruptor "Na loja / Escondido", "Novo produto" e edição (nome, **descrição**, preço, categoria, tamanhos). Produto ganhou `description` e `hidden`; a loja não mostra os escondidos; o detalhe mostra a descrição. `firestore.rules`: só o administrador cria/edita produtos (ninguém apaga). 89 testes passam. Regras publicadas e site republicado.
- 📅 "Gerir produtos" mostra "N produtos sem data → **Pôr datas**": grava `createdAt` com as datas dos produtos de exemplo (ou hoje). 90 testes passam.
- 📏 **Recomendador de tamanhos** (05/12/2026): no detalhe do produto, "Qual é o meu tamanho?" pede altura e peso (ou peito e cintura em "Tenho as medidas"; pé em cm nos sapatos) e mostra "Recomendado para ti: M". Medidas guardadas só na conta (`users/{uid}/profile/sizes`). Ficheiros: `size_profile.dart`, `size_recommender.dart`, `size_finder_sheet.dart`. `flutter analyze` limpo; **testes por correr** — o Windows (Smart App Control) passou a bloquear o `flutter_tester.exe`.
- 🧪 **06/12/2026**: Smart App Control desligado → `flutter test` volta a correr. Corrigido o detalhe: a linha "Tamanho" + "Qual é o meu tamanho?" saía do ecrã em telemóveis estreitos (agora `Wrap`, o botão desce de linha). **102 testes passam.** Site publicado com o recomendador (antes da correção). Commit `e7620b9`.
- 🧍 **06/12/2026 — Provador desenhado** (`lib/widgets/fitting_room.dart`, regras `tryOn` em `size_recommender.dart`): silhueta desenhada pelas medidas, peça fictícia (t-shirt, hoodie com capuz/bolso, calças) nas cores da marca; trocar de tamanho mostra rugas se apertada, tecido amontoado se compridas. **109 testes passam** (`test/fitting_room_test.dart`).
- 🧊 **06/12/2026 — Provador em 3D** (`lib/widgets/fitting_room_3d.dart`): motor 3D pequeno feito à mão (anéis/elipsoides, rotação, luz, ordem de desenho por partes); manequim bege com a peça oliva (mangas, capuz, calças); "Arrasta para rodar". Substitui o desenho 2D. Depois: arrastar na vertical inclina a câmara (de cima a de baixo, até ±80°), com a ordem de desenho trocada quando se vê de baixo.
- 📄 **README.md** reescrito em português: o que a app faz, tecnologia, comandos, como publicar e organização das pastas.

> Reconstruído a partir dos ficheiros do projeto — se faltar algo, acrescenta.

Ver também: [[Próximos passos]], [[Decisões]]
