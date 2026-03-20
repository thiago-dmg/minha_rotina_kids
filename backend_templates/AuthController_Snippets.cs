// =============================================================================
// Trechos para o AuthController – servir páginas HTML de reset senha e verify email
// =============================================================================
// 1) Adicione IWebHostEnvironment no construtor (se ainda não tiver) e uma rota
//    para confirmação de e-mail em HTML.
// 2) Coloque os arquivos reset-password.html e verify-email.html na pasta
//    Templates do projeto da API (ou ajuste o caminho em TemplatePath).
// =============================================================================

using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;
using MinhaRotina.Api.Services;
using MinhaRotina.Api.ViewModels.Auth;
using MinhaRotina.ViewModels;

namespace MinhaRotina.Api.Controllers;

[ApiController]
[Route("api/v1/auth")]
public class AuthController : ControllerBase
{
    private readonly IWebHostEnvironment _env;

    public AuthController(IWebHostEnvironment env)
    {
        _env = env;
    }

    // ... (mantenha Login, VerifyEmail como API, ForgotPassword, ResetPassword POST iguais)

    // ================================
    // PÁGINA REDEFINIR SENHA (HTML bonito)
    // ================================
    [HttpGet("/reset-password")]
    public IActionResult ResetPasswordPage([FromQuery] string token)
    {
        var html = LoadTemplate("reset-password.html");
        if (string.IsNullOrEmpty(html))
            return Content(GetResetPasswordFallbackHtml(token), "text/html");

        html = html.Replace("{{TOKEN}}", System.Net.WebUtility.HtmlEncode(token ?? ""));
        return Content(html, "text/html; charset=utf-8");
    }

    // ================================
    // PÁGINA CONFIRMAÇÃO DE E-MAIL (HTML bonito)
    // Executa a verificação e exibe resultado na página.
    // ================================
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
}
