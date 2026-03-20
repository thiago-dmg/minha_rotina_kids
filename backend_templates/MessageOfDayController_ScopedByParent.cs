using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;

namespace MinhaRotina.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/message")]
public class MessageOfDayController : ControllerBase
{
    private readonly AppDbContext _context;

    public MessageOfDayController(AppDbContext context)
    {
        _context = context;
    }

    /// <summary>
    /// Obtém o Id do pai (usuário logado) a partir dos claims do JWT.
    /// Se seu token usar outro claim (ex.: "ParentId"), troque para: User.FindFirst("ParentId")?.Value
    /// </summary>
    private Guid? GetCurrentParentUserId()
    {
        var value = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
            ?? User.FindFirst("sub")?.Value
            ?? User.FindFirst("ParentId")?.Value;
        if (string.IsNullOrEmpty(value) || !Guid.TryParse(value, out var id))
            return null;
        return id;
    }

    // GET /api/v1/message/random
    [HttpGet("random")]
    public async Task<IActionResult> GetRandom()
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        var query = _context.MessageTemplates
            .Where(x => x.ParentUserId == parentId);

        var msg = await query
            .OrderBy(x => Guid.NewGuid())
            .FirstOrDefaultAsync();

        if (msg == null)
            return NotFound("Nenhuma mensagem cadastrada");

        return Ok(new
        {
            msg.Id,
            msg.Text,
            msg.Reference,
            msg.IsDefault
        });
    }

    // GET /api/v1/message/next?currentId=GUID
    [HttpGet("next")]
    public async Task<IActionResult> GetNext([FromQuery] Guid currentId)
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        var messages = await _context.MessageTemplates
            .Where(x => x.ParentUserId == parentId)
            .OrderBy(x => x.CreatedAt)
            .ToListAsync();

        if (!messages.Any())
            return NotFound("Nenhuma mensagem cadastrada");

        var currentIndex = messages.FindIndex(x => x.Id == currentId);

        if (currentIndex == -1 || currentIndex == messages.Count - 1)
        {
            var first = messages.First();
            return Ok(new
            {
                first.Id,
                first.Text,
                first.Reference,
                first.IsDefault
            });
        }

        var next = messages[currentIndex + 1];
        return Ok(new
        {
            next.Id,
            next.Text,
            next.Reference,
            next.IsDefault
        });
    }
}
