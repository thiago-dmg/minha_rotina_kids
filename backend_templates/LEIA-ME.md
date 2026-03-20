# Páginas HTML de Auth (reset senha e confirmação de e-mail)

Estas páginas devem ser servidas pelo backend para que os links enviados por e-mail abram uma tela bonita (igual ao app), em vez de JSON ou HTML simples.

## Onde colocar no projeto da API

1. Copie a pasta `backend_templates` para o projeto da API (por exemplo `MinhaRotina.Api/Templates` ou `MinhaRotina.Api/wwwroot/templates`).
2. No `.csproj`, garanta que os `.html` sejam copiados para o output:
   ```xml
   <ItemGroup>
     <None Update="Templates\*.html">
       <CopyToOutputDirectory>PreserveNewest</CopyToOutputDirectory>
     </None>
   </ItemGroup>
   ```
3. Use o **`AuthController_Completo.cs`** no seu projeto (substitui o `AuthController` atual) ou copie os métodos e helpers do `AuthController_Snippets.cs`.

## Rotas

| Rota | Uso |
|------|-----|
| `GET /reset-password?token=xxx` | Página de redefinir senha (formulário). POST vai para `POST /api/v1/auth/reset-password`. |
| `GET /verify-email?token=xxx` | Página de confirmação de e-mail. Executa a verificação e exibe sucesso ou erro em HTML. |

## Links no e-mail

- Redefinição de senha: `{BaseUrl}/reset-password?token={Token}`
- Confirmação de e-mail: `{BaseUrl}/verify-email?token={Token}`

## Redirecionamento para o app

Após **confirmação de e-mail** ou **alteração de senha** com sucesso, as páginas redirecionam para o app via deep link:

- `minharotinakids://login`

O botão "Abrir aplicativo" e o redirect automático (na página de reset, após 3 s) usam esse link.

## Por que a tela de confirmação de e-mail aparece quebrada ({{TITLE}}, {{MESSAGE}})?

O link do e-mail **não pode** apontar para o arquivo estático (ex.: `/templates/verify-email.html`). Ele precisa chamar uma **rota do controller** que:

1. Carrega o HTML do arquivo
2. Valida o token, marca o e-mail como verificado no banco
3. **Substitui** no HTML os placeholders `{{TITLE}}`, `{{MESSAGE}}`, `{{ICON_CLASS}}`, `{{BUTTON_LABEL}}`, `{{BUTTON_URL}}`
4. Devolve o HTML já preenchido

Use a rota **GET /verify-email?token=xxx** do `AuthController_Snippets.cs` (método `VerifyEmailPage`). O link no e-mail de confirmação deve ser: **`{BaseUrl}/verify-email?token={Token}`** (sem `templates/` no caminho).

## Placeholders (verify-email.html)

O backend deve preencher apenas:

- `{{ICON_CLASS}}` — `success` ou `error` (ícones são SVG no próprio HTML)
- `{{TITLE}}` — título da mensagem
- `{{MESSAGE}}` — texto explicativo
- `{{BUTTON_LABEL}}` — texto do botão (ex.: "Abrir aplicativo")
- `{{BUTTON_URL}}` — URL do botão (ex.: `minharotinakids://login`)
