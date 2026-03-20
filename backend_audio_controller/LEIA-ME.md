# AudioController (ElevenLabs)

Copie `AudioController.cs` para o seu projeto da API .NET.

## Dependências

- `GenerateAudioRequest` em `MinhaRotina.Api.ViewModels.Sound` (já referenciado no using).
- `ResultViewModel<T>` no mesmo namespace ou adicione o using correto (ex.: `MinhaRotina.Api.ViewModels`).

## Appsettings.json

```json
"ElevenLabs": {
  "ApiKey": "...",
  "VoiceId": "7s3YtmzXx3fjwUtedUN0",
  "ModelId": "eleven_multilingual_v2"
}
```

O controller lê com `_config["ElevenLabs:ApiKey"]`, `_config["ElevenLabs:VoiceId"]`, `_config["ElevenLabs:ModelId"]`.

## Comportamento

| Situação | Retorno |
|----------|---------|
| `request` ou `request.Text` vazio | `BadRequest(ResultViewModel<string>("Texto do áudio não informado"))` |
| ElevenLabs retorna erro | `StatusCode((int)response.StatusCode, ResultViewModel<string>(error))` |
| `audioBytes` vazio | `StatusCode(500, ResultViewModel<string>("Resposta de áudio vazia."))` |
| Exceção | `StatusCode(500, ResultViewModel<string>($"Erro ao gerar áudio: {ex.Message}"))` |
| Sucesso | `File(audioBytes, "audio/mpeg")` |
