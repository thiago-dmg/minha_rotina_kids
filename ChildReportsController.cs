using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;

namespace MinhaRotina.Api.Controllers;

[ApiController]
[Route("api/v1/children/{childId:guid}/rewards")]
public class ChildReportsController : ControllerBase
{
    private readonly AppDbContext _context;

    public ChildReportsController(AppDbContext context)
    {
        _context = context;
    }

    [HttpGet("statement")]
    public async Task<IActionResult> GetStatement(
        Guid childId,
        DateTime startDate,
        DateTime endDate)
    {
        var childExists = await _context.Children
            .AnyAsync(x => x.Id == childId);

        if (!childExists)
            return NotFound("Criança não encontrada");

        // Período: início do startDate e fim do endDate (dia inteiro inclusivo)
        var start = startDate.Date;
        var end = endDate.Date.AddDays(1).AddTicks(-1);

        // Tasks no período
        var tasks = await _context.TaskCompletions
            .Where(t => t.ChildId == childId &&
                        t.CompletedAt >= start &&
                        t.CompletedAt <= end)
            .Include(t => t.TaskTemplate)
            .ToListAsync();

        var tasksCompleted = tasks.Count;
        var pointsEarned = tasks.Sum(t => t.TaskTemplate?.Points ?? 0);

        // Resgates no período
        var redemptions = await _context.RewardRedemptions
            .Where(r => r.ChildId == childId &&
                        r.RedeemedAt >= start &&
                        r.RedeemedAt <= end)
            .Include(r => r.RewardTemplate)
            .ToListAsync();

        var rewardsRedeemed = redemptions.Count;
        var pointsSpent = redemptions.Sum(r => r.PointsSpent);

        return Ok(new
        {
            period = new { startDate, endDate },
            tasksCompleted,
            rewardsRedeemed,
            pointsEarned,
            pointsSpent,
            balance = pointsEarned - pointsSpent
        });
    }
}
