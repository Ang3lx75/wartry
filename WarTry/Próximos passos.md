---
type: note
tags: [wartry, tarefas]
created: 2026-11-25
updated: 2026-12-02
summary: Sugestões ordenadas do que fazer a seguir na Wartry.
---
# Próximos passos

Ordem sugerida: primeiro o que é rápido e desbloqueia o resto.

## 🔥 Agora (rápido)
- [x] **Corrigir o teste** `test/widget_test.dart` — feito a 25/11/2026: 4 testes (título e produtos, categoria, pesquisa vazia, favorito). Correr com `flutter test`.
- [x] **Ecrã de detalhe do produto** — feito a 25/11/2026: imagem grande, nome, preço, tamanhos, coração e botão "Adicionar ao carrinho" (por agora só mostra uma mensagem; falta o carrinho a sério).
- [x] **Ecrã Favoritos** — feito a 25/11/2026: grelha com os favoritos, contador, mensagem quando está vazio e botão "Ver produtos".

## 🛒 Depois (o coração da loja)
- [x] **Carrinho** — feito a 26/11/2026: linhas com tamanho e quantidade (− / +, caixote), total em €, contador no saco, "Ver carrinho" na mensagem, "Entrar para finalizar" se não houver sessão.
- [x] **Encomendas** — feito a 02/12/2026: checkout com morada e pagamento na entrega, grava em `orders`, "As minhas encomendas" no Perfil.
- [ ] **Publicar `firestore.rules`** outra vez na consola (a regra de `orders` agora exige `status == pendente`).
- [ ] Testar uma encomenda no telemóvel e ver o documento em `orders` na consola.
- [ ] Pagamentos online (MB Way / cartão, ex.: Stripe) — por agora só pagamento na entrega.
- [ ] Mudar o estado das encomendas (enviada/entregue) — por agora só na consola.
- [x] **Guardar estado** — feito a 01/12/2026: favoritos e carrinho gravados com `shared_preferences` a cada alteração **e** quando a app vai para segundo plano ou fecha.
- [x] **Gestão de estado** — feito a 02/12/2026 com **Riverpod**: `lib/state/providers.dart` (favoritos, carrinho, separador, dados da loja); `HomeScreen` e detalhe leem daí.

## ☁️ Firebase
- [x] Código do Firebase na app (pacotes, `FirebaseAuthService`, Gradle) — feito a 26/11/2026.
- [x] Projeto Firebase `wartry-115ea` criado e `google-services.json` na app — 26/11/2026. A app liga-se ao Firebase no emulador.
- [x] Produtos no **Firestore** em vez de `mock_products.dart` — feito a 26/11/2026 (código; falta criar a base de dados na consola — ver [[Firestore - Produtos]]).
- [x] Criar a base de dados **Firestore** na consola e abrir a app em debug uma vez (enche os produtos) — feito a 27/11/2026 (base `(default)`, eur3, modo de teste; app aberta no Xiaomi). ✅ Confirmado na consola: a coleção `products` tem os 8 documentos.
- [x] **Instalar a app no telemóvel a sério** (Xiaomi) — feito a 27/11/2026.
- [x] Apertar as **regras do Firestore** (produtos só leitura) — feito a 27/11/2026: leitura livre, escrita bloqueada; tudo o resto fechado.
- [x] Regras para encomendas/favoritos (só o dono lê/escreve) — escritas a 02/12/2026 em `firestore.rules` (ver [[Firestore - Produtos]]).
- [x] Favoritos e carrinho **na nuvem** com sessão iniciada — código feito a 02/12/2026 (`FirestoreStorage`; ao entrar, o que havia sem sessão passa para a conta).
- [x] **Publicar `firestore.rules`** na consola — feito a 02/12/2026 (regras de `users/` e `orders` em vigor).
- [ ] Testar no telemóvel: entrar, pôr favorito/carrinho, sair e voltar a entrar (e noutro telemóvel com a mesma conta).
- [ ] Imagens no **Firebase Storage** (preenche `imageUrl`).
- [x] **Ecrãs de login** (Entrar / Criar conta / Perfil) — feito a 25/11/2026 com contas **locais** (só em memória).
- [x] **Ligar o login ao Firebase Auth** — código feito a 26/11/2026; liga-se sozinho quando o `google-services.json` estiver em `android/app/`.
- [x] Conta criada no emulador aparece na consola em **Authentication → Usuários** — confirmado a 26/11/2026.
- [x] "Esqueci-me da palavra-passe" — feito a 02/12/2026 (código + testes).
- [ ] Testar o email de recuperação no telemóvel com uma conta real (ver se chega e se não cai no spam).

## 🎨 Polimento
- [ ] Logótipo e ícone da app com as cores da [[Paleta de cores]].
- [ ] Ecrã de arranque (splash) ameixa.
- [ ] Ordenar por preço / novidades.
- [ ] Mudar a `description` do `pubspec.yaml` e o `README.md` (ainda dizem "A new Flutter project").

## 🧰 Organização
- [x] Pôr o projeto no **Git** — feito a 27/11/2026 (primeiro commit `a613c01`). Dá para voltar atrás se algo partir.
- [x] Enviar para o **GitHub** — feito a 27/11/2026 com o **GitHub Desktop**: repositório privado `Ang3lx75/wartry`.
- [ ] Depois de cada bloco de trabalho, no GitHub Desktop: escrever uma frase em baixo à esquerda → **Commit to main** → **Push origin**.

Ver também: [[Ideias]], [[Wartry - Visão geral]]
