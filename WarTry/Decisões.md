---
type: note
tags: [wartry, decisoes]
created: 2026-11-25
updated: 2026-12-06
status: growing
summary: Registo das escolhas feitas no projeto e o motivo.
---
# Decisões

| Data | Decisão | Porquê |
|---|---|---|
| 23/11/2026 | App em **Flutter** | Uma só base de código para Android (e iOS mais tarde) |
| 24/11/2026 | Começar com **produtos falsos** (`mock_products.dart`) | Construir a interface antes de ter base de dados |
| 24/11/2026 | **Firebase** como backend (planeado) | Produtos, imagens (Storage) e contas de utilizador |
| 25/11/2026 | Paleta fechada de **3 cores** | Identidade visual própria — ver [[Paleta de cores]] |
| 25/11/2026 | Textos em **português de Portugal** e preço `29,90 €` | Público português |

| 25/11/2026 | Login feito primeiro com **contas locais** (`LocalAuthService`), atrás de um molde `AuthService` | Dá para ver e testar os ecrãs já; o Firebase entra depois trocando uma linha |
| 25/11/2026 | Palavra-passe com **mínimo de 6 caracteres** | É o mínimo do Firebase Auth |

| 26/11/2026 | Identificador Android **`pt.wartry.app`** | Nome próprio da marca; a Play Store não aceita `com.example` e mudar depois obriga a refazer o Firebase |
| 26/11/2026 | Configurar o Firebase **à mão na consola** (sem Firebase CLI) | Não há Node.js instalado; o `google-services.json` chega para Android |
| 26/11/2026 | Se o Firebase falhar ao arrancar, **usa contas locais** | A app nunca deixa de abrir, e os testes não precisam de internet |

| 26/11/2026 | Carrinho **na memória** por agora; máximo 10 unidades por linha | Primeiro a interface; guardar na conta vem com o Firestore |
| 26/11/2026 | Finalizar compra **exige conta** | Uma encomenda tem de estar ligada a alguém |

| 26/11/2026 | Produtos vêm do **Firestore** (coleção `products`); se falhar, usa `mock_products` | A loja abre sempre, mesmo sem internet, e os testes não precisam do Firebase |
| 26/11/2026 | A app **enche o Firestore sozinha** (só em modo debug) se a coleção estiver vazia | Não há Firebase CLI para importar dados; assim não é preciso escrever os 8 produtos à mão |

| 27/11/2026 | Regras do Firestore: **produtos só de leitura**, tudo o resto fechado | Ninguém pode mudar preços ou apagar produtos pela app; os produtos mudam-se na consola |
| 27/11/2026 | Código no **Git** e no **GitHub**, em repositório **privado** | Cópia de segurança e histórico de alterações; privado porque é um projeto pessoal e inclui a configuração do Firebase |
| 27/11/2026 | O `google-services.json` **fica no repositório** | Sem ele a app não compila; não é uma palavra-passe — quem protege os dados são as regras do Firestore |
| 27/11/2026 | Enviar alterações com o **GitHub Desktop** | Mais simples que a linha de comandos; não há `gh` instalado |

| 01/12/2026 | Gravar favoritos e carrinho também **ao sair da app** (`WidgetsBindingObserver`), mas nunca antes de terminarem de carregar | Garante que nada se perde se o Android fechar a app; e evita gravar listas vazias por cima do que estava guardado |
| 02/12/2026 | **Riverpod** (sem geração de código) para o estado partilhado; pesquisa e categoria ficam locais no `HomeScreen` | Carrinho, favoritos e separador são usados por vários ecrãs sem passar callbacks; o `MyApp(auth, products, storage)` continua igual e troca os serviços com `overrides`, por isso os testes não mudaram |
| 02/12/2026 | Recuperar palavra-passe com Firebase: `user-not-found` conta como sucesso e a mensagem é genérica ("Se houver uma conta…") | Não revelar que emails têm conta; nas contas locais dá erro, para os testes apanharem o caso |
| 02/12/2026 | Dados do utilizador em `users/{uid}/...`; encomendas em `orders` com `userId`, só criadas pela app (sem alterar/apagar) | Uma regra cobre favoritos e carrinho; uma encomenda feita não deve poder ser mudada pelo cliente |
| 02/12/2026 | Ao entrar, favoritos/carrinho de visitante **juntam-se** à conta (mesma peça soma quantidades) e o telemóvel fica limpo; ao sair, a app fica vazia | Quem enche o carrinho e carrega em "Entrar para finalizar" não pode perder as peças; os dados da conta não devem ficar à vista depois de sair |

| 02/12/2026 | Encomendas em `orders` com **pagamento na entrega**; guardam nome e preço do momento; carrinho só se esvazia depois de o servidor confirmar | Pagamentos online precisam de conta num fornecedor (Stripe/MB Way) e servidor; assim a loja já aceita encomendas e o preço não muda se o produto mudar |
| 02/12/2026 | "Novidades" ordena por `createdAt`; produtos sem data ficam no fim, o id mais alto primeiro. Ordenação é local (não usa `orderBy` do Firestore) | Os 8 produtos já no Firestore não têm data; com poucos produtos ordenar na app é simples e funciona com filtro e pesquisa |
| 02/12/2026 | Versão **web** no Firebase Hosting (`wartry-115ea.web.app`) para amigos testarem, em vez de app iOS | Funciona em iPhone/Android/PC só com um link, sem Mac nem conta Apple paga |
| 02/12/2026 | Ícone e splash gerados por `flutter_launcher_icons` / `flutter_native_splash` (config no `pubspec.yaml`) a partir de PNGs em `assets/` | Um só comando refaz todas as plataformas se o logótipo mudar |
| 04/12/2026 | Animações feitas à mão (`lib/widgets/animations.dart`) com controladores, sem pacotes nem temporizadores | Sem dependências novas; os testes não ficam com temporizadores pendentes |
| 04/12/2026 | Administrador = documento `admins/{uid}` no Firestore (criado na consola), não um email no código | Não fica nenhum email no código nem nas regras; dá para ter vários admins sem mudar a app |
| 04/12/2026 | Estados só avançam: pendente → enviada → entregue; cancelar só antes de entregue. Regras do Firestore validam o mesmo | Um engano não estraga o histórico e um admin não consegue mexer noutros campos da encomenda |
| 04/12/2026 | Lembrar só o **email** no aparelho (nunca a palavra-passe); a palavra-passe fica para o gestor do telemóvel/navegador via autofill | Guardar palavras-passe na app seria inseguro; o autofill do sistema já o faz de forma segura |
| 04/12/2026 | O cliente só cancela a encomenda enquanto está **pendente** (a regra está na app e no `firestore.rules`) | Depois de enviada já há custos de envio; aí só o administrador pode cancelar |
| 04/12/2026 | Pagamentos online com **Stripe Checkout** (página do Stripe) + servidor no **Netlify Functions** (não Cloud Functions), em modo de teste | O Blaze pedia pré-pagamento de 30 € e o Netlify é grátis e sem cartão; a chave secreta não pode estar na app; a página do Stripe trata cartão, MB WAY e segurança sem guardarmos dados de cartões |
| 04/12/2026 | O preço cobrado vem dos `products` no servidor e `paid` só o webhook escreve | A app pode ser adulterada; o servidor é a única fonte de verdade para dinheiro |
| 04/12/2026 | Encomenda paga online já não pode ser cancelada pelo cliente | Precisa de reembolso, que o administrador faz no painel do Stripe |
| 04/12/2026 | **Conta de parceiro** (dono das peças) separada da de comprador; cada produto tem `ownerId` e o parceiro só edita os seus, o administrador edita todos | Permite mais parceiros no futuro sem darem acesso à loja toda |
| 04/12/2026 | Fotos dos produtos no **Cloudinary** (grátis), com envio assinado pelo servidor do Netlify | O Firebase Storage exige o Blaze (pré-pagamento de 30 €); o parceiro tem de pôr fotos sozinho a partir da app |
| 04/12/2026 | Parceiro ainda **não** vê encomendas; pagamentos continuam todos na conta Stripe da loja | Começar pelo essencial (produtos e fotos); dividir pagamentos fica para o Stripe Connect |
| 04/12/2026 | O parceiro **também compra** com a mesma conta; os 8 produtos atuais ficam do **administrador** | Menos código e o parceiro testa a loja como cliente; ele gere só as peças que criar |
| 04/12/2026 | Tipo de conta escolhido ao **criar conta** (Comprador/Parceiro); "Parceiro" fica **pendente** até o administrador aprovar | Qualquer pessoa pode pedir, mas só pessoas aprovadas põem peças à venda |
| 04/12/2026 | **Contas de parceiro desligadas** (`kPartnersEnabled = false`); o **administrador põe todas as peças** | Os parceiros podiam desistir por preguiça de meter as peças; o código fica pronto para voltar a ligar |
| 05/12/2026 | Recomendador com **altura/peso e medidas opcionais**; medidas **só na conta** (nunca no aparelho) | Altura/peso é rápido; peito/cintura dão mais precisão; são dados pessoais, o utilizador quis na conta |
| 06/12/2026 | Provador **desenhado em código** (silhueta + peça fictícia), não 3D nem IA | Sem fotos nem modelos 3D ainda; grátis, sem pacotes, funciona no site; as medidas reais das peças entram depois |
| 06/12/2026 | Provador passa a **3D feito em código** (motor próprio no CustomPainter), não ficheiros `.glb` | O 2D parecia pouco; assim o manequim muda com as medidas, roda, não precisa de pacotes nem de modelos pesados |
| 06/12/2026 | `main.dart.js` e ficheiros de arranque do site com `no-cache` (`firebase.json`) | Com `max-age=3600` o telemóvel ficava até 1 hora com a versão antiga depois de publicar |
| 04/12/2026 | Produtos **escondem-se** (`hidden`) em vez de se apagarem; ids novos = maior id + 1 | Apagar partia carrinhos e encomendas antigas; ids numéricos seguem os 8 atuais |

> Quando tomarmos uma decisão nova, acrescenta-se aqui uma linha.

Ver também: [[Histórico]]
