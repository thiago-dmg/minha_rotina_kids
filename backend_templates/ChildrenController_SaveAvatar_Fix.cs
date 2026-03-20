// =============================================================================
// Correção: salvar avatar COM extensão e retornar URL com extensão
// Substitua o método SaveAvatar no ChildrenController por esta versão.
// O app já envia o arquivo com nome (ex: avatar.jpg); o backend passa a usar
// a extensão do arquivo recebido e a devolver na URL (ex: /storage/avatars/.../avatar.jpg).
// Registros já salvos sem extensão continuarão com a URL antiga até a próxima
// atualização de foto.
// =============================================================================

// No método SaveAvatar, troque a implementação por:

private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
{
    ".jpg", ".jpeg", ".png", ".gif", ".webp"
};

private async Task<string?> SaveAvatar(IFormFile? avatar, Guid parentId)
{
    if (avatar == null || avatar.Length == 0)
        return null;

    var extension = Path.GetExtension(avatar.FileName);
    if (string.IsNullOrEmpty(extension) || !AllowedExtensions.Contains(extension))
        extension = ".jpg";

    var folderPath = Path.Combine(
        _env.WebRootPath,
        "storage",
        "avatars",
        parentId.ToString()
    );

    if (!Directory.Exists(folderPath))
        Directory.CreateDirectory(folderPath);

    var fileName = "avatar" + extension;
    var filePath = Path.Combine(folderPath, fileName);

    using var stream = new FileStream(filePath, FileMode.Create);
    await avatar.CopyToAsync(stream);

    return $"/storage/avatars/{parentId}/{fileName}";
}
