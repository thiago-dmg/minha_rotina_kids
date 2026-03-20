# Páginas de confirmação e reset – conteúdo completo para copiar

Use este arquivo para copiar no seu projeto da API.  
**Placeholders:** o backend substitui `{{TOKEN}}`, `{{ICON_CLASS}}`, `{{TITLE}}`, `{{MESSAGE}}`, `{{BUTTON_LABEL}}`, `{{BUTTON_URL}}` conforme o `AuthController_Snippets.cs`.

---

## 1. Arquivo: `Templates/verify-email.html`

Salve na pasta `Templates` do projeto da API (ex.: `MinhaRotina.Api/Templates/verify-email.html`).

```html
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Confirmação de e-mail - Minha Rotina Kids</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Nunito:wght@400;600;700&display=swap" rel="stylesheet">
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      background: #EFF6FA;
      font-family: 'Nunito', sans-serif;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .card {
      background: #fff;
      border-radius: 24px;
      box-shadow: 0 4px 16px rgba(0,0,0,0.08);
      max-width: 400px;
      width: 100%;
      padding: 32px 28px;
      text-align: center;
    }
    .logo-row {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      margin-bottom: 24px;
    }
    .logo-star { color: #5FB8E1; font-size: 20px; }
    .logo-title { font-size: 1.25rem; font-weight: 700; color: #34495E; }
    .icon-wrap {
      width: 80px;
      height: 80px;
      margin: 0 auto 24px;
      border-radius: 50%;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .icon-wrap .icon-success,
    .icon-wrap .icon-error { display: none; }
    .icon-wrap.success .icon-success,
    .icon-wrap.error .icon-error { display: block; }
    .icon-wrap.success { background: #E8F5E9; }
    .icon-wrap.success svg { stroke: #4CAF50; }
    .icon-wrap.error { background: #FFEBEE; }
    .icon-wrap.error svg { stroke: #c62828; }
    .icon-wrap svg { width: 48px; height: 48px; }
    h2 {
      margin: 0 0 12px;
      font-size: 20px;
      font-weight: 700;
      color: #34495E;
    }
    .message {
      margin: 0 0 28px;
      font-size: 16px;
      color: #424242;
      line-height: 1.4;
    }
    .btn {
      display: inline-block;
      padding: 14px 32px;
      font-size: 16px;
      font-weight: 700;
      font-family: inherit;
      color: #fff;
      background: #5FB8E1;
      border: none;
      border-radius: 12px;
      cursor: pointer;
      text-decoration: none;
    }
    .btn:hover { background: #4fa8d1; }
  </style>
</head>
<body>
  <div class="card">
    <div class="logo-row">
      <span class="logo-star">★</span>
      <span class="logo-title">Minha Rotina Kids</span>
      <span class="logo-star">★</span>
    </div>
    <div class="icon-wrap {{ICON_CLASS}}">
      <span class="icon-success">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M20 6L9 17l-5-5"/></svg>
      </span>
      <span class="icon-error">
        <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M15 9l-6 6M9 9l6 6"/></svg>
      </span>
    </div>
    <h2>{{TITLE}}</h2>
    <p class="message">{{MESSAGE}}</p>
    <a href="{{BUTTON_URL}}" class="btn" id="btnOpenApp">{{BUTTON_LABEL}}</a>
  </div>
  <script>
    (function() {
      var btn = document.getElementById('btnOpenApp');
      if (btn && btn.href && btn.href.indexOf('minharotinakids') !== -1)
        setTimeout(function() { window.location.href = btn.href; }, 3000);
    })();
  </script>
</body>
</html>
```

---

## 2. Arquivo: `Templates/reset-password.html`

Salve na pasta `Templates` do projeto da API.

```html
<!DOCTYPE html>
<html lang="pt-BR">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Redefinir senha - Minha Rotina Kids</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Nunito:wght@400;600;700&display=swap" rel="stylesheet">
  <style>
    * { box-sizing: border-box; }
    body {
      margin: 0;
      min-height: 100vh;
      background: #EFF6FA;
      font-family: 'Nunito', sans-serif;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .card {
      background: #fff;
      border-radius: 24px;
      box-shadow: 0 4px 16px rgba(0,0,0,0.08);
      max-width: 400px;
      width: 100%;
      padding: 32px 28px;
    }
    .logo-row {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      margin-bottom: 24px;
    }
    .logo-star { color: #5FB8E1; font-size: 20px; }
    .logo-title { font-size: 1.25rem; font-weight: 700; color: #34495E; }
    h2 {
      margin: 0 0 8px;
      font-size: 20px;
      font-weight: 700;
      color: #34495E;
      text-align: center;
    }
    .subtitle {
      margin: 0 0 28px;
      font-size: 14px;
      color: #424242;
      text-align: center;
    }
    .field { margin-bottom: 16px; }
    .field label {
      display: block;
      font-size: 14px;
      font-weight: 600;
      color: #333;
      margin-bottom: 6px;
    }
    .input-wrap {
      display: flex;
      align-items: center;
      background: #F0F4F7;
      border: 1px solid #E0E6EB;
      border-radius: 12px;
      padding: 0 12px;
    }
    .input-wrap:focus-within { border-color: #5FB8E1; outline: none; }
    .input-wrap input {
      flex: 1;
      border: none;
      background: none;
      padding: 14px 8px;
      font-size: 16px;
      font-family: inherit;
    }
    .input-wrap input::placeholder { color: #A0A0A0; }
    .input-wrap .icon-svg {
      color: #5FB8E1;
      width: 20px;
      height: 20px;
      flex-shrink: 0;
      margin-right: 8px;
    }
    .input-wrap .toggle {
      background: none;
      border: none;
      cursor: pointer;
      color: #5c6b73;
      padding: 8px;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .input-wrap .toggle svg { width: 20px; height: 20px; }
    .btn {
      width: 100%;
      padding: 14px 24px;
      margin-top: 12px;
      margin-bottom: 8px;
      font-size: 16px;
      font-weight: 700;
      font-family: inherit;
      color: #fff;
      background: #5FB8E1;
      border: none;
      border-radius: 12px;
      cursor: pointer;
    }
    .btn:hover { background: #4fa8d1; }
    .btn:disabled { opacity: 0.7; cursor: not-allowed; }
    .links { text-align: center; margin-top: 24px; }
    .links a {
      display: block;
      margin: 8px 0;
      font-size: 14px;
      color: #34495E;
      text-decoration: underline;
    }
    .links a:hover { color: #5FB8E1; }
    .error {
      font-size: 14px;
      color: #c00;
      margin-top: 8px;
      text-align: center;
    }
    .success-wrap { text-align: center; padding: 16px 0; }
    .success-wrap .icon-wrap {
      width: 72px;
      height: 72px;
      margin: 0 auto 20px;
      border-radius: 50%;
      background: #E8F5E9;
      display: flex;
      align-items: center;
      justify-content: center;
    }
    .success-wrap .icon-wrap svg { width: 40px; height: 40px; stroke: #4CAF50; }
  </style>
</head>
<body>
  <div class="card">
    <div class="logo-row">
      <span class="logo-star">★</span>
      <span class="logo-title">Minha Rotina Kids</span>
      <span class="logo-star">★</span>
    </div>
    <h2>Redefinir sua senha</h2>
    <p class="subtitle">Digite sua nova senha abaixo</p>

    <form id="form">
      <input type="hidden" name="Token" id="token" value="{{TOKEN}}">

      <div class="field">
        <label for="newPassword">Nova Senha</label>
        <div class="input-wrap">
          <span class="icon-svg">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M19 11H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v3a2 2 0 01-2 2z"/><path d="M7 11V7a5 5 0 0110 0v4"/></svg>
          </span>
          <input type="password" name="NewPassword" id="newPassword" placeholder="••••••••" minlength="6" required>
          <button type="button" class="toggle" id="togglePw" aria-label="Mostrar senha" title="Mostrar senha">
            <svg class="icon-eye" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
            <svg class="icon-eye-off" style="display:none;" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17.94 17.94A10.07 10.07 0 0112 20c-7 0-11-8-11-8a18.45 18.45 0 015.06-5.94M9.9 4.24A9.12 9.12 0 0112 4c7 0 11 8 11 8a18.5 18.5 0 01-2.16 3.19m-6.72-1.07a3 3 0 11-4.24-4.24"/><line x1="1" y1="1" x2="23" y2="23"/></svg>
          </button>
        </div>
      </div>

      <div class="field">
        <label for="confirmPassword">Confirmar Nova Senha</label>
        <div class="input-wrap">
          <span class="icon-svg">
            <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M19 11H5a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v3a2 2 0 01-2 2z"/><path d="M7 11V7a5 5 0 0110 0v4"/></svg>
          </span>
          <input type="password" id="confirmPassword" placeholder="Confirme sua nova senha" minlength="6">
          <button type="button" class="toggle" id="toggleConfirm" aria-label="Mostrar senha" title="Mostrar senha">
            <svg class="icon-eye" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg>
            <svg class="icon-eye-off" style="display:none;" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M17.94 17.94A10.07 10.07 0 0112 20c-7 0-11-8-11-8a18.45 18.45 0 015.06-5.94M9.9 4.24A9.12 9.12 0 0112 4c7 0 11 8 11 8a18.5 18.5 0 01-2.16 3.19m-6.72-1.07a3 3 0 11-4.24-4.24"/><line x1="1" y1="1" x2="23" y2="23"/></svg>
          </button>
        </div>
      </div>

      <p id="error" class="error" style="display:none;"></p>
      <button type="submit" class="btn" id="submitBtn">Redefinir Senha</button>
    </form>

    <div class="links">
      <a href="/">Voltar para Configurações</a>
      <a href="/privacy">Política de Privacidade</a>
    </div>
  </div>

  <script>
    (function() {
      var form = document.getElementById('form');
      var newPw = document.getElementById('newPassword');
      var confirmPw = document.getElementById('confirmPassword');
      var errorEl = document.getElementById('error');
      var submitBtn = document.getElementById('submitBtn');
      var card = document.querySelector('.card');
      var APP_DEEP_LINK = 'minharotinakids://login';

      function showError(msg) {
        errorEl.textContent = msg;
        errorEl.style.display = 'block';
      }
      function hideError() {
        errorEl.textContent = '';
        errorEl.style.display = 'none';
      }

      function toggleVisibility(inputId, btn) {
        var input = document.getElementById(inputId);
        var eye = btn.querySelector('.icon-eye');
        var eyeOff = btn.querySelector('.icon-eye-off');
        if (input.type === 'password') {
          input.type = 'text';
          eye.style.display = 'none';
          eyeOff.style.display = 'block';
          btn.setAttribute('aria-label', 'Ocultar senha');
          btn.setAttribute('title', 'Ocultar senha');
        } else {
          input.type = 'password';
          eye.style.display = 'block';
          eyeOff.style.display = 'none';
          btn.setAttribute('aria-label', 'Mostrar senha');
          btn.setAttribute('title', 'Mostrar senha');
        }
      }
      document.getElementById('togglePw').onclick = function() { toggleVisibility('newPassword', this); };
      document.getElementById('toggleConfirm').onclick = function() { toggleVisibility('confirmPassword', this); };

      function showSuccess() {
        card.innerHTML =
          '<div class="logo-row">' +
            '<span class="logo-star">★</span><span class="logo-title">Minha Rotina Kids</span><span class="logo-star">★</span>' +
          '</div>' +
          '<div class="success-wrap">' +
            '<div class="icon-wrap"><svg viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M20 6L9 17l-5-5"/></svg></div>' +
            '<h2>Senha alterada com sucesso!</h2>' +
            '<p class="subtitle">Você será redirecionado para o aplicativo.</p>' +
          '</div>';
        setTimeout(function() { window.location.href = APP_DEEP_LINK; }, 3000);
      }

      form.onsubmit = function(e) {
        e.preventDefault();
        hideError();
        if (newPw.value.length < 6) {
          showError('Digite uma senha com pelo menos 6 caracteres');
          return;
        }
        if (newPw.value !== confirmPw.value) {
          showError('As senhas não coincidem');
          return;
        }
        submitBtn.disabled = true;
        submitBtn.textContent = 'Redefinindo...';

        var fd = new FormData();
        fd.append('Token', document.getElementById('token').value);
        fd.append('NewPassword', newPw.value);

        fetch('/api/v1/auth/reset-password', { method: 'POST', body: fd })
          .then(function(r) { return r.json().then(function(data) { return { ok: r.ok, data: data }; }); })
          .then(function(result) {
            if (result.ok) {
              showSuccess();
            } else {
              showError(result.data.errors && result.data.errors[0] ? result.data.errors[0] : 'Token inválido ou expirado');
              submitBtn.disabled = false;
              submitBtn.textContent = 'Redefinir Senha';
            }
          })
          .catch(function() {
            showError('Erro ao conectar com o servidor.');
            submitBtn.disabled = false;
            submitBtn.textContent = 'Redefinir Senha';
          });
      };
    })();
  </script>
</body>
</html>
```

---

## 3. Código C# para o AuthController

Integre no seu `AuthController`: injete `IWebHostEnvironment`, use `LoadTemplate` e as rotas abaixo. Ajuste namespaces (`MinhaRotina.Api`, `AppDbContext`, etc.) conforme seu projeto.

**Rotas:**

- `GET /reset-password?token=xxx` → devolve o HTML do reset com `{{TOKEN}}` substituído.
- `GET /verify-email?token=xxx` → valida o token, marca e-mail verificado, devolve o HTML com `{{TITLE}}`, `{{MESSAGE}}`, `{{ICON_CLASS}}`, `{{BUTTON_LABEL}}`, `{{BUTTON_URL}}` (deep link `minharotinakids://login`).

**Trecho completo (copie e adapte):**

```csharp
// No construtor do AuthController, adicione:
private readonly IWebHostEnvironment _env;

public AuthController(IWebHostEnvironment env)
{
    _env = env;
}

// Rota da página de redefinir senha
[HttpGet("/reset-password")]
public IActionResult ResetPasswordPage([FromQuery] string token)
{
    var html = LoadTemplate("reset-password.html");
    if (string.IsNullOrEmpty(html))
        return Content(GetResetPasswordFallbackHtml(token), "text/html");

    html = html.Replace("{{TOKEN}}", System.Net.WebUtility.HtmlEncode(token ?? ""));
    return Content(html, "text/html; charset=utf-8");
}

// Rota da página de confirmação de e-mail (executa a verificação e exibe resultado)
[HttpGet("/verify-email")]
public async Task<IActionResult> VerifyEmailPage(
    [FromQuery] string token,
    [FromServices] AppDbContext context)
{
    var html = LoadTemplate("verify-email.html");
    if (string.IsNullOrEmpty(html))
        return RedirectToAction(nameof(VerifyEmail), new { token });

    const string appDeepLink = "minharotinakids://login";
    string title, message, iconClass, buttonLabel, buttonUrl;

    if (string.IsNullOrWhiteSpace(token))
    {
        title = "Link inválido";
        message = "O link de confirmação está incompleto.";
        iconClass = "error";
        buttonLabel = "Abrir aplicativo";
        buttonUrl = appDeepLink;
    }
    else
    {
        var verification = await context.EmailVerificationTokens
            .Include(x => x.ParentUser)
            .FirstOrDefaultAsync(x => x.Token == token);

        if (verification == null)
        {
            title = "Link inválido ou expirado";
            message = "O link de confirmação não é válido ou já expirou. Você pode solicitar um novo no app.";
            iconClass = "error";
            buttonLabel = "Abrir aplicativo";
            buttonUrl = appDeepLink;
        }
        else if (verification.ExpiresAt < DateTime.UtcNow)
        {
            title = "Link expirado";
            message = "Este link de confirmação já expirou. Faça login e solicite um novo e-mail de confirmação se necessário.";
            iconClass = "error";
            buttonLabel = "Abrir aplicativo";
            buttonUrl = appDeepLink;
        }
        else
        {
            var parent = verification.ParentUser;
            parent.EmailVerified = true;
            context.EmailVerificationTokens.Remove(verification);
            await context.SaveChangesAsync();

            title = "E-mail confirmado com sucesso!";
            message = "Sua conta está ativa. Você será redirecionado para o aplicativo.";
            iconClass = "success";
            buttonLabel = "Abrir aplicativo";
            buttonUrl = appDeepLink;
        }
    }

    html = html
        .Replace("{{TITLE}}", System.Net.WebUtility.HtmlEncode(title))
        .Replace("{{MESSAGE}}", System.Net.WebUtility.HtmlEncode(message))
        .Replace("{{ICON_CLASS}}", iconClass)
        .Replace("{{BUTTON_LABEL}}", System.Net.WebUtility.HtmlEncode(buttonLabel))
        .Replace("{{BUTTON_URL}}", buttonUrl);

    return Content(html, "text/html; charset=utf-8");
}

private string LoadTemplate(string fileName)
{
    var path = Path.Combine(_env.ContentRootPath, "Templates", fileName);
    if (!System.IO.File.Exists(path))
        return string.Empty;
    return System.IO.File.ReadAllText(path, System.Text.Encoding.UTF8);
}

private static string GetResetPasswordFallbackHtml(string token)
{
    var t = System.Net.WebUtility.HtmlEncode(token ?? "");
    return $@"<!DOCTYPE html><html><head><meta charset='utf-8'><title>Redefinir senha</title></head><body>
<h2>Redefinir senha</h2>
<form method='post' action='/api/v1/auth/reset-password'>
<input type='hidden' name='Token' value='{t}'/>
<label>Nova senha</label><br/><input type='password' name='NewPassword'/><br/><br/>
<button type='submit'>Redefinir senha</button>
</form></body></html>";
}
```

---

## Resumo do que você precisa fazer no backend

1. Criar a pasta `Templates` na raiz do projeto da API (ou onde estiver o `ContentRootPath`).
2. Colar o HTML da **seção 1** em `Templates/verify-email.html`.
3. Colar o HTML da **seção 2** em `Templates/reset-password.html`.
4. No `.csproj`, garantir que os HTML sejam copiados para o output:
   ```xml
   <ItemGroup>
     <None Update="Templates\*.html">
       <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
     </None>
   </ItemGroup>
   ```
5. No `AuthController`, adicionar `IWebHostEnvironment` no construtor e colar os métodos da **seção 3** (ajustando namespace e `AppDbContext` se necessário).

Pronto. Confirmação de e-mail e reset de senha passam a usar essas páginas e, em caso de sucesso, redirecionam para o app (`minharotinakids://login`) após 3 segundos (ou ao clicar em "Abrir aplicativo").
