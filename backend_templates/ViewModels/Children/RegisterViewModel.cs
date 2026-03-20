namespace MinhaRotina.Api.ViewModels.Children;

/// <summary>
/// ViewModel para criar/editar filho via [FromForm] (multipart).
/// BirthDate vem como string (yyyy-MM-dd ou vazio) porque o form envia sempre o campo;
/// o controller faz o parse para DateOnly? (string vazia → null).
/// </summary>
public class RegisterViewModel
{
    public string Name { get; set; } = string.Empty;

    /// <summary>
    /// Data de nascimento no formato yyyy-MM-dd ou vazio. O controller converte para DateOnly? (vazio = null).
    /// </summary>
    public string? BirthDate { get; set; }
}
