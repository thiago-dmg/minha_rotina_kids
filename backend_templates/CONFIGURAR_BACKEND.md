# O que configurar no backend

## 1. Tela de confirmação de e-mail quebrada ({{TITLE}}, {{MESSAGE}})

**Causa:** O link do e-mail está abrindo o HTML estático (`/templates/verify-email.html`) em vez de uma rota que preenche os placeholders.

**Solução:**

- Adicione no `AuthController` o método **VerifyEmailPage** (e o **GET /verify-email**) do arquivo `AuthController_Snippets.cs`.
- Injete `IWebHostEnvironment` no construtor do controller.
- Coloque o arquivo `verify-email.html` na pasta **Templates** do projeto da API (não sirva esse arquivo como estático na URL do link).
- O **link no e-mail de confirmação** deve ser:  
  **`https://sua-api.azurewebsites.net/verify-email?token={Token}`**  
  (rota do controller, sem `templates/` no caminho).

Assim, ao clicar no link, o backend valida o token, atualiza o banco e devolve o HTML já com título, mensagem e botão preenchidos.

---

## 2. Redirecionar para o app após sucesso

**Reset de senha:** O template `reset-password.html` já tem:
- Redirect automático para `minharotinakids://login` após 3 segundos.
- Botão visível **"Abrir aplicativo"** para o usuário tocar se o redirect não abrir o app.

Atualize o HTML de reset de senha no backend com a versão mais recente deste repositório.

**Confirmação de e-mail:** A página preenchida pelo **VerifyEmailPage** já tem o botão "Abrir aplicativo" e um script que redireciona para `minharotinakids://login` após 3 segundos. O usuário abre o app na tela de login e entra com a senha.

---

## 3. Usuário “já logado” após confirmar e-mail

Hoje o fluxo é: confirmar e-mail → abrir app na tela de login → usuário digita a senha.

Para o usuário **já entrar logado** após confirmar o e-mail seria preciso:

1. **Backend:** Após marcar o e-mail como verificado, gerar um **JWT** (ou token de uso único) e colocar no link de redirect, por exemplo:  
   `minharotinakids://login?token=JWT_AQUI`
2. **App Flutter:** Tratar o deep link com query `token`, chamar a API para validar (se necessário) e guardar o token; em seguida navegar para a home.

Isso exige alteração no backend (gerar token e montar a URL) e no app (tratar o parâmetro no deep link e fazer login automático). Se quiser, podemos detalhar esse fluxo em um próximo passo.
