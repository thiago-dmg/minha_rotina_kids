using System.Security.Claims;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;
using MinhaRotina.Api.ViewModels.Messages;

namespace MinhaRotina.Api.Controllers;

[Authorize]
[ApiController]
[Route("api/v1/messages")]
public class MessagesController : ControllerBase
{
    private readonly AppDbContext _context;

    public MessagesController(AppDbContext context)
    {
        _context = context;
    }

    /// Se seu token usar outro claim (ex.: "ParentId"), use User.FindFirst("ParentId")?.Value
    private Guid? GetCurrentParentUserId()
    {
        var value = User.FindFirst(ClaimTypes.NameIdentifier)?.Value
            ?? User.FindFirst("sub")?.Value
            ?? User.FindFirst("ParentId")?.Value;
        if (string.IsNullOrEmpty(value) || !Guid.TryParse(value, out var id))
            return null;
        return id;
    }

    // =========================
    // CREATE
    // =========================
    [HttpPost]
    public async Task<IActionResult> Create([FromBody] CreateMessageViewModel model)
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        if (model.IsDefault)
        {
            var defaults = await _context.MessageTemplates
                .Where(x => x.ParentUserId == parentId && x.IsDefault)
                .ToListAsync();

            foreach (var msg in defaults)
                msg.IsDefault = false;
        }

        var message = new MessageTemplate
        {
            Text = model.Text,
            Reference = model.Reference,
            IsDefault = model.IsDefault,
            ParentUserId = parentId,
            CreatedAt = DateTime.UtcNow
        };

        _context.MessageTemplates.Add(message);
        await _context.SaveChangesAsync();

        return CreatedAtAction(nameof(GetById), new { id = message.Id }, message);
    }

    // =========================
    // GET ALL
    // =========================
    [HttpGet]
    public async Task<IActionResult> GetAll()
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        var messages = await _context.MessageTemplates
            .Where(x => x.ParentUserId == parentId)
            .OrderByDescending(x => x.CreatedAt)
            .ToListAsync();

        return Ok(messages);
    }

    // =========================
    // GET BY ID
    // =========================
    [HttpGet("{id:guid}")]
    public async Task<IActionResult> GetById(Guid id)
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        var message = await _context.MessageTemplates
            .FirstOrDefaultAsync(x => x.Id == id && x.ParentUserId == parentId);

        if (message == null)
            return NotFound("Mensagem não encontrada");

        return Ok(message);
    }

    // =========================
    // UPDATE
    // =========================
    [HttpPut("{id:guid}")]
    public async Task<IActionResult> Update(Guid id, [FromBody] UpdateMessageViewModel model)
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        if (!ModelState.IsValid)
            return BadRequest(ModelState);

        var message = await _context.MessageTemplates
            .FirstOrDefaultAsync(x => x.Id == id && x.ParentUserId == parentId);

        if (message == null)
            return NotFound("Mensagem não encontrada");

        if (model.IsDefault)
        {
            var defaults = await _context.MessageTemplates
                .Where(x => x.ParentUserId == parentId && x.IsDefault)
                .ToListAsync();

            foreach (var msg in defaults)
                msg.IsDefault = false;
        }

        message.Text = model.Text;
        message.Reference = model.Reference;
        message.IsDefault = model.IsDefault;
        message.UpdatedAt = DateTime.UtcNow;

        await _context.SaveChangesAsync();

        return Ok(message);
    }

    // =========================
    // DELETE
    // =========================
    [HttpDelete("{id:guid}")]
    public async Task<IActionResult> Delete(Guid id)
    {
        var parentId = GetCurrentParentUserId();
        if (parentId == null)
            return Unauthorized();

        var message = await _context.MessageTemplates
            .FirstOrDefaultAsync(x => x.Id == id && x.ParentUserId == parentId);

        if (message == null)
            return NotFound("Mensagem não encontrada");

        _context.MessageTemplates.Remove(message);
        await _context.SaveChangesAsync();

        return NoContent();
    }
}
