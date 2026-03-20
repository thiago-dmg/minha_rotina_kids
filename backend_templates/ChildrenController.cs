using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;
using MinhaRotina.Api.ViewModels.Children;

namespace MinhaRotina.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/children")]
public class ChildrenController : ControllerBase
{
    private readonly AppDbContext _context;
    private readonly IWebHostEnvironment _env;

    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".gif", ".webp"
    };

    public ChildrenController(AppDbContext context, IWebHostEnvironment env)
    {
        _context = context;
        _env = env;
    }

    // =========================================
    // CREATE - Apenas 1 filho por pai
    // =========================================
    [HttpPost]
    public async Task<IActionResult> Create(
        [FromForm] RegisterViewModel model,
        IFormFile? avatar)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        var parentId = Guid.Parse(User.FindFirst("ParentId")!.Value);

        var childExists = await _context.Children
            .AnyAsync(c => c.ParentUserId == parentId);

        if (childExists)
            return BadRequest("Este pai já possui um filho cadastrado.");

        // Se BirthDate não for enviado, deixa null (não inferir data).
        var avatarUrl = await SaveAvatar(avatar, parentId);

        var child = new Child
        {
            ParentUserId = parentId,
            Name = model.Name,
            BirthDate = model.BirthDate,
            AvatarUrl = avatarUrl,
            CreatedAt = DateTime.UtcNow
        };

        _context.Children.Add(child);
        await _context.SaveChangesAsync();

        return Ok(new
        {
            child.Id,
            child.Name,
            child.BirthDate, // API retorna em yyyy-MM-dd (serialização padrão do .NET)
            child.AvatarUrl,
            child.CreatedAt
        });
    }

    // =========================================
    // GET - Retorna o filho do pai logado
    // =========================================
    [HttpGet("me")]
    public async Task<IActionResult> GetMyChild()
    {
        var parentId = Guid.Parse(User.FindFirst("ParentId")!.Value);

        var child = await _context.Children
            .Where(c => c.ParentUserId == parentId)
            .Select(c => new
            {
                c.Id,
                c.Name,
                c.BirthDate,
                c.AvatarUrl,
                c.CreatedAt
            })
            .FirstOrDefaultAsync();

        if (child == null)
            return NotFound("Filho não encontrado.");

        return Ok(new
        {
            child.Id,
            child.Name,
            BirthDate = FormatBirthDate(child.BirthDate),
            child.AvatarUrl,
            child.CreatedAt
        });
    }

    // =========================================
    // UPDATE
    // =========================================
    [HttpPut]
    public async Task<IActionResult> Update(
        [FromForm] RegisterViewModel model,
        IFormFile? avatar)
    {
        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        var parentId = Guid.Parse(User.FindFirst("ParentId")!.Value);

        var child = await _context.Children
            .FirstOrDefaultAsync(c => c.ParentUserId == parentId);

        if (child == null)
            return NotFound("Filho não encontrado.");

        child.Name = model.Name;
        child.BirthDate = ParseBirthDate(model.BirthDate);

        if (avatar != null)
        {
            child.AvatarUrl = await SaveAvatar(avatar, parentId);
        }

        await _context.SaveChangesAsync();

        return Ok(new
        {
            child.Id,
            child.Name,
            child.BirthDate,
            child.AvatarUrl
        });
    }

    // =========================================
    // DELETE
    // =========================================
    [HttpDelete]
    public async Task<IActionResult> Delete()
    {
        var parentId = Guid.Parse(User.FindFirst("ParentId")!.Value);

        var child = await _context.Children
            .FirstOrDefaultAsync(c => c.ParentUserId == parentId);

        if (child == null)
            return NotFound("Filho não encontrado.");

        _context.Children.Remove(child);
        await _context.SaveChangesAsync();

        return Ok("Filho removido com sucesso.");
    }

    // =========================================
    // Método privado para salvar avatar (com extensão)
    // =========================================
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
}
