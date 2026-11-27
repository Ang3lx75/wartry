---
type: note
tags: [wartry, firebase, guia]
created: 2026-11-26
updated: 2026-11-26
status: growing
summary: Passos na consola do Firebase para ligar as contas a sério (feitos por ti, no browser).
---
# Firebase — Configurar

O código já está pronto. Falta criar o projeto no Firebase (com a tua conta Google) e trazer **um ficheiro** para a pasta da app.

## Passos (± 10 minutos)
> ✅ Feito a 26/11/2026 — projeto `wartry-115ea`. Na consola nova, "Adicionar app" está em **Configurações → Configurações do projeto → Seus apps**, e o login em **Segurança → Authentication**.

- [x] **1. Criar o projeto** — vai a https://console.firebase.google.com → **Adicionar projeto** → nome `Wartry`. O Google Analytics pode ficar desligado.
- [x] **2. Adicionar a app Android** — no projeto, carrega no ícone do **Android**:
  - Nome do pacote Android: **`pt.wartry.app`** (tem de ser exatamente este)
  - Alcunha: `Wartry`
  - SHA-1: deixa em branco (não é preciso para email/palavra-passe)
- [x] **3. Descarregar o `google-services.json`** e pô-lo nesta pasta:
  `C:\Users\silva\wartry\android\app\`
  (ao lado do `build.gradle.kts`). Os passos seguintes do assistente ("Adicionar SDK") podes saltar, já estão feitos.
- [x] **4. Ativar o login por email** — menu **Build → Authentication → Começar → Email/palavra-passe → Ativar → Guardar**.
- [x] **5. Dizer ao Claude "já está"** — ele confirma o ficheiro, compila e testa.

## Como funciona
- Sem o `google-services.json`, a app usa **contas locais** (perdem-se ao fechar).
- Com o ficheiro, a app liga-se ao Firebase sozinha: as contas ficam guardadas e a sessão mantém-se depois de fechares a app.
- As contas criadas aparecem na consola em **Authentication → Utilizadores**.

## Se algo falhar
- "O registo com email ainda não está ativo no Firebase." → falta o passo 4.
- Erro de compilação a falar de `package name` → o nome no passo 2 não é `pt.wartry.app`.
- Aviso "Building with plugins requires symlink support" → liga o **Modo de Programador** do Windows (Definições → Sistema → Para programadores).

Ver também: [[Próximos passos]], [[Decisões]]
