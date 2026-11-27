---
type: note
tags: [wartry, historico]
created: 2026-11-25
updated: 2026-11-27
summary: Linha do tempo do que já foi feito na Wartry.
---
# Histórico

### 23/11/2026
- Criado o projeto Flutter `wartry`.

### 24/11/2026
- Preparada a compilação para **Android** (Gradle).
- Criado o modelo `Product` e a lista de **8 produtos falsos**.

### 25/11/2026
- Criadas as **3 cores da marca** (ameixa, bege, oliva) e aplicadas ao tema.
- Ecrã **Início**: pesquisa, categorias, grelha de produtos em 2 colunas.
- **Cartão de produto** com coração de favorito e imagem de substituição.
- Barra de baixo com 4 separadores (3 ainda "em breve").
- App compilada para Android.
- Ligado o **Obsidian** como cérebro do projeto (este cofre).
- Teste de exemplo trocado por **4 testes reais** da app — todos passam.
- Novo **ecrã de detalhe do produto** (`product_detail_screen.dart`): abre ao tocar no cartão, escolha de tamanho, favorito sincronizado com o Início. +3 testes (7 no total, todos passam).
- **Ecrã Favoritos** a funcionar (dentro do `home_screen.dart`, com a grelha partilhada `_buildProductGrid`). +2 testes (9 no total, todos passam).
- **Contas de utilizador**: ecrãs Entrar e Criar conta, separador Perfil (convite para entrar / "Olá, Nome" + Terminar sessão). Contas locais por agora, preparadas para Firebase. Corrigida uma linha que saía do ecrã no Entrar. +9 testes (18 no total, todos passam).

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

> Reconstruído a partir dos ficheiros do projeto — se faltar algo, acrescenta.

Ver também: [[Próximos passos]], [[Decisões]]
