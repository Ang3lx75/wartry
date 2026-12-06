---
type: note
tags: [wartry, tarefas]
created: 2026-11-25
updated: 2026-12-06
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
- [x] **Publicar `firestore.rules`** outra vez na consola — feito a 02/12/2026 (regra de `orders` exige `status == pendente`).
- [x] Testar uma encomenda no telemóvel e ver o documento em `orders` na consola. — testado a 04/12/2026 ✅
- [x] **Pagamentos online** (cartão / MB WAY com Stripe, modo de teste) — código feito a 04/12/2026: servidor grátis no Netlify em `payments/`, escolha no checkout, "Pagar agora" nas encomendas. Ver [[Pagamentos - Stripe]].
- [x] Contas **Stripe** e **Netlify**, chave da conta de serviço do Firebase — feito a 04/12/2026.
- [x] Variáveis no Netlify, servidor publicado (público) e webhook no Stripe — feito a 04/12/2026.
- [ ] (Opcional) Ativar **MB WAY** no Stripe → Definições → Métodos de pagamento.
- [x] `firestore.rules` publicadas (agora pelo terminal: `firebase.cmd deploy --only firestore:rules`) e site republicado — 04/12/2026.
- [x] Testar no site: encomenda com cartão `4242 4242 4242 4242` → "Paga" — testado a 04/12/2026 ✅
- [x] **Mudar o estado das encomendas** — código feito a 04/12/2026: Perfil → "Gerir encomendas" (só administrador).
- [x] **Publicar `firestore.rules`** outra vez na consola (regras de `admins` e de `update` em `orders`) — feito a 04/12/2026.
- [x] Criar o documento `admins/{o teu UID}` no Firestore — feito a 04/12/2026.
- [x] Site republicado com "Gerir encomendas" — 04/12/2026.
- [x] Botão "Gerir encomendas" aparece no site (iPhone) com a conta de administrador — confirmado a 04/12/2026 (era a versão antiga em cache).
- [x] Marcar uma encomenda como enviada e ver o estado mudar na conta do cliente — testado a 04/12/2026 ✅
- [x] **Cliente cancela a própria encomenda** enquanto está pendente — código feito a 04/12/2026 ("As minhas encomendas" → abrir → "Cancelar encomenda").
- [x] **Publicar `firestore.rules`** outra vez na consola (o dono pode passar a sua de pendente → cancelada) — feito a 04/12/2026.
- [x] Site republicado com "Cancelar encomenda" — 04/12/2026.
- [x] Testar no site: cancelar uma encomenda pendente como cliente e ver "Cancelada" em "Gerir encomendas". — testado a 04/12/2026 ✅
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
- [x] Testar no telemóvel: entrar, pôr favorito/carrinho, sair e voltar a entrar (e noutro telemóvel com a mesma conta). — testado a 04/12/2026 ✅
- [ ] **Fotos dos produtos** — põe-nas o administrador em "Gerir produtos" (ver em baixo). O Firebase Storage exige o Blaze; as fotos vão para o **Cloudinary** (grátis).

## 🛍️ Gerir produtos (o administrador põe as peças) — decidido a 04/12/2026
- [x] **"Gerir produtos"** no Perfil (só administrador): adicionar, editar (nome, **descrição**, preço, categoria, tamanhos) e esconder/mostrar peças — código feito a 04/12/2026.
- [x] `firestore.rules`: só o administrador cria/edita `products` (ninguém apaga; esconde-se) — escrito a 04/12/2026.
- [x] **Publicar as regras** e republicar o site com "Gerir produtos" — feito a 04/12/2026.
- [ ] Testar no site/telemóvel: criar uma peça, editá-la, escondê-la e ver que some da loja.
- [ ] **Fotos com Cloudinary** (⏸️ as fotos reais só chegam depois de falar com os parceiros — 06/12/2026; o código pode ficar pronto antes): criar conta grátis; o servidor no Netlify assina cada envio (segredo só no Netlify); a app envia a foto e guarda o link em `imageUrl`.
- [x] Site republicado sem a escolha "Comprador / Parceiro" — 04/12/2026.

## 📏 Recomendador de tamanhos — 05/12/2026
- [x] Código: "Qual é o meu tamanho?" no detalhe (altura/peso, "Tenho as medidas", pé nos sapatos); medidas na conta.
- [x] Regras do recomendador verificadas com o `dart` (28/28 certas, cópia sem Flutter) — 06/12/2026. `flutter test --platform chrome` com Opera/Edge fica pendurado (não serve).
- [x] Smart App Control desligado e `flutter test` a correr — 06/12/2026: **102 testes passam** (corrigida a linha "Tamanho", que saía do ecrã em telemóveis estreitos).
- [x] Site republicado com a correção da linha "Tamanho" — 06/12/2026.
- [x] Site republicado com o recomendador — 06/12/2026.
- [ ] Experimentar no site num hoodie, nas calças e nas sapatilhas.
- [x] **Provador desenhado** — 06/12/2026: "Experimentar no provador" no detalhe (t-shirts, hoodies, calças); silhueta com as medidas + peça fictícia; trocar de tamanho mostra apertada/fica bem/larga e curta/comprida. 109 testes passam.
- [x] Site republicado com o provador — 06/12/2026.
- [x] **Provador em 3D** (feito em código, sem ficheiros) — 06/12/2026: manequim com volumes pelas medidas, roda com o dedo, luz e sombra. 109 testes passam.
- [x] Site republicado com o provador 3D — 06/12/2026. Confirmado no telemóvel ✅
- [x] Arrastar em **todas as direções** (também ver de cima e de baixo) — 06/12/2026.
- [x] Site republicado com o arrastar em todas as direções — 06/12/2026.
- [ ] Experimentar o provador no telemóvel (t-shirt, hoodie e calças, trocar de tamanho).
- [ ] Quando houver peças reais: medidas reais de cada peça (peito/comprimento) em vez das habituais do tamanho.
- [ ] (Ideia) Afinar as tabelas com as medidas reais das peças (cada marca veste diferente).

## 💤 Conta de parceiro — EM PAUSA (desligada a 04/12/2026)
Para já é o administrador quem põe todas as peças (os parceiros podiam desistir por preguiça de as meter). O código fica pronto: para voltar a ligar, `kPartnersEnabled = true` em `lib/state/providers.dart`.
- [x] Tipo de conta "parceiro" (`partners/{uid}`), escolha "Comprador / Parceiro" ao criar conta, pedido pendente e "Aprovar parceiros" para o administrador — feito a 04/12/2026 (regras publicadas).
- [ ] (Se voltar) Testar: criar conta como Parceiro, ver "à espera de aprovação", aprovar e ver "Área do parceiro".
- [ ] (Se voltar) Produtos com `ownerId` (os 8 atuais ficam do administrador); o administrador escolhe o dono de cada peça; o parceiro vê as suas em "Os meus produtos" (e talvez as edite).
- [ ] (Se voltar) Parceiro vê as encomendas com peças dele; Stripe Connect para dividir pagamentos.
- Decidido (se voltar): o parceiro **também pode comprar** (mesma conta); só fica parceiro depois de o administrador aprovar.

## 🔐 Contas
- [x] **Ecrãs de login** (Entrar / Criar conta / Perfil) — feito a 25/11/2026 com contas **locais** (só em memória).
- [x] **Ligar o login ao Firebase Auth** — código feito a 26/11/2026; liga-se sozinho quando o `google-services.json` estiver em `android/app/`.
- [x] Conta criada no emulador aparece na consola em **Authentication → Usuários** — confirmado a 26/11/2026.
- [x] "Esqueci-me da palavra-passe" — feito a 02/12/2026 (código + testes).
- [x] **Lembrar o email** ao voltar a entrar + preenchimento automático — feito a 04/12/2026.
- [x] Testar no telemóvel e no site: sair, voltar a "Entrar" e ver o email já escrito. — testado a 04/12/2026 ✅
- [x] Testar o email de recuperação no telemóvel com uma conta real (ver se chega e se não cai no spam). — testado a 04/12/2026 ✅

## 🎨 Polimento
- [x] **Logótipo e ícone** com as cores da [[Paleta de cores]] — feito a 02/12/2026 (W bege + traço oliva sobre ameixa). Para mudar: trocar `assets/icon/*.png` e `dart run flutter_launcher_icons`.
- [x] Ver o ícone e o splash no Xiaomi (desinstalar e reinstalar se o ícone antigo ficar em cache). — testado a 04/12/2026 ✅
- [x] **Ecrã de arranque (splash) ameixa** — feito a 02/12/2026 com `flutter_native_splash` (refazer: `dart run flutter_native_splash:create`).
- [x] **Ordenar por preço / novidades** — feito a 02/12/2026: botão ao lado da pesquisa.
- [x] **Animações** em botões, cartões, coração, saco, separadores e mudança de ecrã — feito a 04/12/2026.
- [x] Site republicado com as animações — 04/12/2026.
- [x] Ver as animações no Xiaomi. — testado a 04/12/2026 ✅
- [x] Botão **"Pôr datas"** em "Gerir produtos" (aparece quando há produtos sem `createdAt`; usa as datas de `mock_products.dart`) — código feito a 04/12/2026.
- [ ] Republicar o site, abrir "Gerir produtos" como administrador e carregar em **"Pôr datas"** (os 8 produtos ainda não têm data no Firestore).
- [x] Mudar o `README.md` — feito a 04/12/2026 (o que faz, tecnologia, comandos, pastas, administrador).

## 🌐 Versão web
- [x] **Publicar a versão web** — feito a 02/12/2026: https://wartry-115ea.web.app
- [x] Republicar o site com o ícone e o splash novos — feito a 04/12/2026.
- [x] Testar no site: criar conta, favoritos, carrinho e uma encomenda (no PC e no iPhone). — testado a 04/12/2026 ✅
- [ ] Para atualizar o site depois de mudanças: `flutter build web` (o Smart App Control já está desligado) e depois `firebase.cmd deploy --only hosting` (no PowerShell usa `firebase.cmd`, não `firebase`).
- [ ] (Opcional) Endereço mais curto: criar um segundo site no Hosting, ex.: `wartry.web.app`, se o nome estiver livre.

## 🧰 Organização
- [x] Pôr o projeto no **Git** — feito a 27/11/2026 (primeiro commit `a613c01`). Dá para voltar atrás se algo partir.
- [x] Enviar para o **GitHub** — feito a 27/11/2026 com o **GitHub Desktop**: repositório privado `Ang3lx75/wartry`.
- [ ] Depois de cada bloco de trabalho, no GitHub Desktop: escrever uma frase em baixo à esquerda → **Commit to main** → **Push origin**.

Ver também: [[Ideias]], [[Wartry - Visão geral]]
