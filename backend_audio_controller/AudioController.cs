using Microsoft.AspNetCore.Mvc;
using MinhaRotina.Api.ViewModels.Sound;

namespace MinhaRotina.Api.Controllers;

[ApiController]
[Route("api/audio")]
public class AudioController : ControllerBase
{
    private readonly IConfiguration _config;

    public AudioController(IConfiguration config)
    {
        _config = config;
    }

    [HttpPost("generate")]
    public async Task<IActionResult> Generate([FromBody] GenerateAudioRequest request)
    {
        try
        {
            // 1. Validar request.Text
            if (request == null || string.IsNullOrWhiteSpace(request.Text))
            {
                return BadRequest(new ResultViewModel<string>("Texto do áudio não informado"));
            }

            var apiKey = _config["ElevenLabs:ApiKey"];
            var voiceId = _config["ElevenLabs:VoiceId"];
            var modelId = _config["ElevenLabs:ModelId"];

            var client = new HttpClient();
            client.DefaultRequestHeaders.Add("xi-api-key", apiKey);
            client.DefaultRequestHeaders.Add("Accept", "audio/mpeg");

            var body = new
            {
                text = request.Text.Trim(),
                model_id = modelId ?? "eleven_multilingual_v2"
            };

            var response = await client.PostAsJsonAsync(
                $"https://api.elevenlabs.io/v1/text-to-speech/{voiceId}",
                body);

            // 3. Tratar erro da ElevenLabs
            if (!response.IsSuccessStatusCode)
            {
                var error = await response.Content.ReadAsStringAsync();
                return StatusCode(
                    (int)response.StatusCode,
                    new ResultViewModel<string>(string.IsNullOrWhiteSpace(error) ? "Erro ao gerar áudio." : error));
            }

            var audioBytes = await response.Content.ReadAsByteArrayAsync();

            // 5. Validar se audioBytes veio vazio
            if (audioBytes == null || audioBytes.Length == 0)
            {
                return StatusCode(500, new ResultViewModel<string>("Resposta de áudio vazia."));
            }

            // 7. Retorno final: mp3 para o Flutter tocar direto
            return File(audioBytes, "audio/mpeg");
        }
        catch (Exception ex)
        {
            // 6. try/catch
            return StatusCode(500, new ResultViewModel<string>($"Erro ao gerar áudio: {ex.Message}"));
        }
    }
}
