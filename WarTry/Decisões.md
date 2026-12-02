---
type: note
tags: [wartry, decisoes]
created: 2026-11-25
updated: 2026-12-02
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

> Quando tomarmos uma decisão nova, acrescenta-se aqui uma linha.

Ver também: [[Histórico]]
