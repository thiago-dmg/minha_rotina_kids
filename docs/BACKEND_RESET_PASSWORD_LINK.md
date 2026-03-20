# Link de "Esqueci minha senha" – backend

## Problema (404)

O e-mail de redefinição de senha está enviando um link para a **própria API**:

```
https://minharotina-api-hpgab2apete8b7fx.brazilsouth-01.azurewebsites.net/reset-password?token=...
```

A API não serve **páginas web** nessa rota; ela só expõe o endpoint **POST** `.../api/v1/auth/reset-password` para enviar a nova senha. Por isso o navegador recebe **HTTP 404** ao abrir o link.

## O que o backend deve fazer

O link que vai **no e-mail** deve apontar para um lugar que:

1. **Mostre uma tela de “nova senha”** (web ou app), **ou**
2. **Abra o app** com o token (deep link / app link).

Ou seja: **não use o domínio da API** como URL do link no e-mail.

### Opção A – Web app (recomendado se existir site)

Se existir um site do Minha Rotina Kids (ex.: `https://minharotina.vercel.app` ou outro):

- Use como base do link: **esse domínio**, não o da API.
- Exemplo de link no e-mail:
  ```
  https://seu-site.com/reset-password?token=63542b51-5aae-4706-b191-bb5897a03381
  ```
- Nessa página, o frontend web:
  - Lê o `token` da URL.
  - Mostra o formulário “Nova senha” / “Confirmar senha”.
  - Ao enviar, chama a **API** com **POST**:
    ```
    POST https://minharotina-api-hpgab2apete8b7fx.brazilsouth-01.azurewebsites.net/api/v1/auth/reset-password
    Body: { "token": "...", "newPassword": "..." }
    ```

### Opção B – Apenas app (deep link / app link)

Se o fluxo for só no app mobile:

- Configure no backend uma **URL de app** (universal link ou custom scheme), por exemplo:
  - `https://app.minharotina.com/reset-password?token=...` (universal link), ou
  - `minharotina://reset-password?token=...` (custom scheme).
- No **e-mail**, use essa URL. Ao clicar no celular, o sistema abre o app; o app já trata a rota `/reset-password` e o parâmetro `token` (via argumentos da rota ou `getResetPasswordTokenFromUri()` na web).
- No **Android/iOS** é preciso configurar **App Links** / **Universal Links** para que o link abra o app em vez do navegador quando for o caso.

### Opção C – API serve uma única página de redirect

Se quiser manter o domínio da API no link:

- No backend, exponha **uma única rota** (ex.: `GET /reset-password`) que:
  - **Não** devolve JSON.
  - Devolve um **HTML mínimo** que:
    - Redireciona para o site (Opção A) com o mesmo `token`, ou
    - Redireciona para o app (Opção B) com o mesmo `token`.
- Assim o link do e-mail pode continuar sendo `https://minharotina-api-.../reset-password?token=...`, mas a resposta é uma página que redireciona para o lugar certo.

## Resumo

| Onde está o link hoje | O que acontece |
|------------------------|----------------|
| `https://minharotina-api-.../reset-password?token=...` | Navegador abre a API → 404 (não há página). |

| Onde o link deve apontar | O que fazer |
|---------------------------|-------------|
| Web app (seu-site.com/reset-password?token=...) | Página com formulário que chama **POST** na API. |
| App (app.minharotina.com ou minharotina://reset-password?token=...) | Configurar deep link; app já tem tela de reset e usa o token. |
| Continuar na API | Implementar GET /reset-password que devolve HTML de redirect para web ou app. |

O **app Flutter** já está pronto: ele usa o token (da URL na web ou dos argumentos da rota no app) e chama `POST .../api/v1/auth/reset-password` com `token` e `newPassword`. O ajuste necessário é **só no link que o backend coloca no e-mail**.
