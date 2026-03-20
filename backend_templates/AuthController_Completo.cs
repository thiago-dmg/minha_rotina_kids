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

    // ================================
    // LOGIN
    // ================================
    [HttpPost("login")]
    public async Task<IActionResult> Login(
        [FromBody] LoginViewModel model,
        [FromServices] AppDbContext context,
        [FromServices] TokenService tokenService)
    {
        if (!ModelState.IsValid)
            return BadRequest(new ResultViewModel<string>("Dados inválidos"));

        var user = await context.ParentUsers
            .FirstOrDefaultAsync(x => x.Email == model.Email);

        if (user == null)
            return Unauthorized(new ResultViewModel<string>("E-mail ou senha inválidos"));

        if (string.IsNullOrWhiteSpace(user.PasswordHash))
        {
            return BadRequest(new ResultViewModel<string>(
                "Conta migrada. Use 'Esqueci a senha' para definir uma nova senha."
            ));
        }

        var passwordValid = BCrypt.Net.BCrypt.Verify(model.Password, user.PasswordHash);

        if (!passwordValid)
            return Unauthorized(new ResultViewModel<string>("E-mail ou senha inválidos"));

        var token = tokenService.GenerateToken(user);

        return Ok(new ResultViewModel<dynamic>(new
        {
            token,
            user.Id,
            user.Name,
            user.Email
        }));
    }

    // ================================
    // VERIFY EMAIL (API – JSON)
    // ================================
    [HttpGet("verify-email")]
    public async Task<IActionResult> VerifyEmail(
        [FromQuery] string token,
        [FromServices] AppDbContext context)
    {
        if (string.IsNullOrWhiteSpace(token))
            return BadRequest(new ResultViewModel<string>("Token inválido"));

        var verification = await context.EmailVerificationTokens
            .Include(x => x.ParentUser)
            .FirstOrDefaultAsync(x => x.Token == token);

        if (verification == null)
            return BadRequest(new ResultViewModel<string>("Token inválido"));

        if (verification.ExpiresAt < DateTime.UtcNow)
            return BadRequest(new ResultViewModel<string>("Token expirado"));

        var parent = verification.ParentUser;
        parent.EmailVerified = true;
        context.EmailVerificationTokens.Remove(verification);
        await context.SaveChangesAsync();

        return Ok(new ResultViewModel<string>("Email confirmado com sucesso"));
    }

    // ================================
    // PÁGINA CONFIRMAÇÃO DE E-MAIL (HTML – link do e-mail)
    // Rota: GET /verify-email?token=xxx
    // ================================
    [HttpGet("/verify-email")]
    public async Task<IActionResult> VerifyEmailPage(
        [FromQuery] string token,
        [FromServices] AppDbContext context)
    {
        var html = LoadTemplate("verify-email.html");
        if (string.IsNullOrEmpty(html))
            return Content(GetVerifyEmailFallbackHtml(token ?? ""), "text/html; charset=utf-8");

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

    // ================================
    // FORGOT PASSWORD
    // ================================
    [HttpPost("forgot-password")]
    public async Task<IActionResult> ForgotPassword(
        [FromBody] ForgotPasswordViewModel email,
        [FromServices] AppDbContext context,
        [FromServices] IEmailService emailService,
        [FromServices] IConfiguration configuration)
    {
        var parent = await context.ParentUsers
            .FirstOrDefaultAsync(x => x.Email == email.Email);

        if (parent == null)
        {
            return Ok(new ResultViewModel<string>(
                "Se o email existir, você receberá instruções."
            ));
        }

        try
        {
            var resetToken = new PasswordResetToken
            {
                ParentUserId = parent.Id
            };

            context.PasswordResetTokens.Add(resetToken);
            await context.SaveChangesAsync();

            var baseUrl = configuration["AppSettings:BaseUrl"]
                ?? $"{Request.Scheme}://{Request.Host}";

            // Link deve apontar para a rota que serve o HTML (com token na query)
            var resetLink = $"{baseUrl}/reset-password?token={resetToken.Token}";

            await emailService.SendEmailAsync(
                parent.Email,
                "Redefinição de senha do app Minha Rotina Kids",
                $@"
Olá,

Clique no link abaixo para redefinir sua senha:

{resetLink}

Se você não solicitou isso, ignore este email.

Equipe Minha Rotina Kids
"
            );

            return Ok(new ResultViewModel<string>(
                "Se o email existir, você receberá instruções."
            ));
        }
        catch
        {
            return StatusCode(500,
                new ResultViewModel<string>("01X03 - Falha interna no servidor"));
        }
    }

    // ================================
    // PÁGINA REDEFINIR SENHA (HTML – link do e-mail)
    // Rota: GET /reset-password?token=xxx
    // ================================
    [HttpGet("/reset-password")]
    public IActionResult ResetPasswordPage([FromQuery] string token)
    {
        var html = LoadTemplate("reset-password.html");
        if (string.IsNullOrEmpty(html))
            return Content(GetResetPasswordFallbackHtml(token ?? ""), "text/html; charset=utf-8");

        html = html.Replace("{{TOKEN}}", System.Net.WebUtility.HtmlEncode(token ?? ""));
        return Content(html, "text/html; charset=utf-8");
    }

    // ================================
    // RESET PASSWORD (POST do formulário)
    // ================================
    [HttpPost("reset-password")]
    public async Task<IActionResult> ResetPassword(
        [FromForm] ResetPasswordViewModel model,
        [FromServices] AppDbContext context)
    {
        var reset = await context.PasswordResetTokens
            .Include(x => x.ParentUser)
            .FirstOrDefaultAsync(x => x.Token == model.Token);

        if (reset == null || reset.ExpiresAt < DateTime.UtcNow)
            return BadRequest(new ResultViewModel<string>("Token inválido ou expirado"));

        var parent = reset.ParentUser;
        parent.PasswordHash = BCrypt.Net.BCrypt.HashPassword(model.NewPassword);
        context.PasswordResetTokens.Remove(reset);
        await context.SaveChangesAsync();

        return Ok(new ResultViewModel<string>("Senha redefinida com sucesso"));
    }

    // ================================
    // Helpers – templates
    // ================================
    private string LoadTemplate(string fileName)
    {
        var path = Path.Combine(_env.ContentRootPath, "Templates", fileName);
        if (!System.IO.File.Exists(path))
            return string.Empty;
        return System.IO.File.ReadAllText(path, System.Text.Encoding.UTF8);
    }

    private static string GetVerifyEmailFallbackHtml(string token)
    {
        var t = System.Net.WebUtility.HtmlEncode(token);
        return $@"<!DOCTYPE html><html><head><meta charset='utf-8'><title>Confirmação de e-mail</title></head><body>
<h2>Confirmação de e-mail</h2>
<p>Token: {t}</p>
<p>Se esta página apareceu, o template verify-email.html não foi encontrado na pasta Templates. Coloque o arquivo e tente novamente.</p>
<p><a href='minharotinakids://login'>Abrir aplicativo</a></p>
</body></html>";
    }

    private static string GetResetPasswordFallbackHtml(string token)
    {
        var t = System.Net.WebUtility.HtmlEncode(token);
        return $@"<!DOCTYPE html><html><head><meta charset='utf-8'><title>Redefinir senha</title></head><body>
<h2>Redefinir senha</h2>
<form method='post' action='/api/v1/auth/reset-password'>
<input type='hidden' name='Token' value='{t}'/>
<label>Nova senha</label><br/><input type='password' name='NewPassword'/><br/><br/>
<button type='submit'>Redefinir senha</button>
</form></body></html>";
    }
}
