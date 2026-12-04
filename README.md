# Wartry

Loja de roupa feita em **Flutter**, com textos em português de Portugal.
Corre no Android e na web: **https://wartry-115ea.web.app**

## O que já faz

- **Catálogo**: pesquisa por nome, filtro por categoria e ordenação por preço ou novidades.
- **Detalhe do produto**: descrição, preço, tamanhos, favorito e "Adicionar ao carrinho".
- **Favoritos e carrinho**: ficam guardados no aparelho e, com sessão iniciada, também na conta.
- **Contas**: entrar, criar conta, recuperar a palavra-passe e lembrar o email.
- **Encomendas**: checkout com morada, pagamento **na entrega** ou **online** (cartão / MB WAY com Stripe, em modo de teste). O cliente pode cancelar enquanto a encomenda está pendente.
- **Administrador** (no Perfil):
  - **Gerir encomendas**: pendente → enviada → entregue (ou cancelada).
  - **Gerir produtos**: criar, editar e esconder/mostrar peças.

Ainda falta: fotos dos produtos (vão para o Cloudinary). Por agora aparece um ícone de cabide.

## Tecnologia

| Parte | Ferramenta |
|---|---|
| App | Flutter + Riverpod (estado) |
| Contas | Firebase Authentication |
| Dados | Cloud Firestore (`products`, `orders`, `users/{uid}`, `admins/{uid}`) |
| Site | Firebase Hosting |
| Pagamentos | Stripe + servidor no Netlify (pasta `payments/`) |

Se o Firebase não estiver disponível, a app abre na mesma com contas locais e os 8 produtos de exemplo.

## Começar

```powershell
flutter pub get
flutter run
```

Para ligar ao Firebase no Android é preciso o ficheiro `android/app/google-services.json` do projeto `wartry-115ea`.

### Verificar

```powershell
flutter analyze
flutter test
```

### Publicar

No PowerShell usa `firebase.cmd` (os scripts `.ps1` estão bloqueados).

```powershell
firebase.cmd deploy --only firestore:rules
```

```powershell
flutter build web; firebase.cmd deploy --only hosting
```

## Organização do código

```
lib/
├── main.dart        → arranque; escolhe Firebase ou versões locais
├── models/          → Product, Order, AppUser
├── services/        → serviços atrás de interfaces (versão Firebase + versão local)
├── state/           → providers do Riverpod (loja, favoritos, carrinho, conta)
├── screens/         → ecrãs (início, detalhe, carrinho, checkout, encomendas, administração)
├── widgets/         → peças reutilizáveis (cartão de produto, campos, animações)
└── theme/           → as 3 cores da marca: ameixa, bege e oliva
test/                → testes (usam serviços falsos, sem Firebase)
payments/            → servidor de pagamentos (Netlify + Stripe)
firestore.rules      → regras de segurança do Firestore
WarTry/              → notas do projeto (cofre Obsidian)
```

### Administrador

Uma conta passa a administrador quando existe o documento `admins/{uid}` no Firestore. Esse documento cria-se à mão na consola.
