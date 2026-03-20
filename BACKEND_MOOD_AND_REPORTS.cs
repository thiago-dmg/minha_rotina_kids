// ========== 1) ChildMoodController – POST com upsert (atualiza se já existir hoje) ==========
// Cole no seu ChildMoodController. Não precisa de método Update separado: o POST passa a fazer upsert.

using Microsoft.AspNetCore.Mvc;
using Microsoft.EntityFrameworkCore;
using MinhaRotina.Api.Data;
using MinhaRotina.Api.ViewModels.Mood;

namespace MinhaRotina.Api.Controllers;

[ApiController]
[Route("api/v1/children/{childId:guid}/mood")]
public class ChildMoodController : ControllerBase
{
    private readonly AppDbContext _context;

    public ChildMoodController(AppDbContext context)
    {
        _context = context;
    }

    // POST - Salvar ou atualizar mood do dia (upsert: se já existir hoje, atualiza)
    [HttpPost]
    public async Task<IActionResult> Save(
        Guid childId,
        [FromBody] CreateDailyMoodViewModel model)
    {
        var today = DateTime.UtcNow.Date;

        var existing = await _context.DailyMoods
            .FirstOrDefaultAsync(x => x.ChildId == childId && x.Date == today);

        if (existing != null)
        {
            existing.Mood = model.Mood;
            await _context.SaveChangesAsync();
            return Ok(existing);
        }

        var mood = new DailyMood
        {
            ChildId = childId,
            Mood = model.Mood,
            Date = today
        };

        _context.DailyMoods.Add(mood);
        await _context.SaveChangesAsync();

        return Ok(mood);
    }

    // GET - Buscar Mood de Hoje
    [HttpGet("today")]
    public async Task<IActionResult> GetToday(Guid childId)
    {
        var today = DateTime.UtcNow.Date;

        var mood = await _context.DailyMoods
            .FirstOrDefaultAsync(x => x.ChildId == childId && x.Date == today);

        if (mood == null)
            return NotFound();

        return Ok(mood);
    }
}

// ========== 2) ChildReportsController – Statement com byDay (extrato por dia) ==========
// Cole no seu ChildReportsController. Retorna por dia + totais consolidados.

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

        var start = startDate.Date;
        var endInclusive = endDate.Date.AddDays(1).AddTicks(-1);

        // Tasks no período
        var tasks = await _context.TaskCompletions
            .Where(t => t.ChildId == childId &&
                        t.CompletedAt >= start &&
                        t.CompletedAt <= endInclusive)
            .Include(t => t.TaskTemplate)
            .ToListAsync();

        var tasksCompleted = tasks.Count;
        var pointsEarned = tasks.Sum(t => t.TaskTemplate?.Points ?? 0);

        // Resgates no período
        var redemptions = await _context.RewardRedemptions
            .Where(r => r.ChildId == childId &&
                        r.RedeemedAt >= start &&
                        r.RedeemedAt <= endInclusive)
            .Include(r => r.RewardTemplate)
            .ToListAsync();

        var rewardsRedeemed = redemptions.Count;
        var pointsSpent = redemptions.Sum(r => r.PointsSpent);

        // Humor por dia no período
        var dailyMoods = await _context.DailyMoods
            .Where(m => m.ChildId == childId &&
                        m.Date >= start &&
                        m.Date <= endInclusive)
            .ToListAsync();

        // Extrato por dia: um item por data no intervalo
        var byDay = new List<object>();
        for (var d = start; d <= endDate.Date; d = d.AddDays(1))
        {
            var dayStart = d;
            var dayEnd = d.AddDays(1).AddTicks(-1);

            var dayTasks = tasks.Where(t => t.CompletedAt >= dayStart && t.CompletedAt <= dayEnd).ToList();
            var dayRedemptions = redemptions.Where(r => r.RedeemedAt >= dayStart && r.RedeemedAt <= dayEnd).ToList();

            var dayTasksCompleted = dayTasks.Count;
            var dayPointsEarned = dayTasks.Sum(t => t.TaskTemplate?.Points ?? 0);
            var dayRewardsRedeemed = dayRedemptions.Count;
            var dayPointsSpent = dayRedemptions.Sum(r => r.PointsSpent);
            var dayBalance = dayPointsEarned - dayPointsSpent;

            var mood = dailyMoods.FirstOrDefault(m => m.Date.Date == d);
            byDay.Add(new
            {
                date = d,
                tasksCompleted = dayTasksCompleted,
                rewardsRedeemed = dayRewardsRedeemed,
                pointsEarned = dayPointsEarned,
                pointsSpent = dayPointsSpent,
                balance = dayBalance,
                mood = mood != null ? (int?)mood.Mood : null
            });
        }

        return Ok(new
        {
            period = new { startDate, endDate },
            tasksCompleted,
            rewardsRedeemed,
            pointsEarned,
            pointsSpent,
            balance = pointsEarned - pointsSpent,
            dailyMoods = dailyMoods.OrderBy(m => m.Date).Select(m => new { date = m.Date, mood = m.Mood }).ToList(),
            byDay
        });
    }
}
