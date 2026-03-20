// ========== ChildTasksController – POST CreateTaskTemplate ==========
// Nova tarefa sempre no final: definir SortOrder = último + 1 (ignorar model.SortOrder).

// Substitua o bloco que cria o task (após a validação "Já existe uma tarefa com esse nome") por:

        var lastOrder = await _context.TaskTemplates
            .Where(x => x.ChildId == childId && x.IsActive)
            .MaxAsync(x => (int?)x.SortOrder) ?? 0;

        var task = new TaskTemplate
        {
            ChildId = childId,
            Title = model.Title.Trim(),
            Time = model.Time,
            DurationMinutes = model.DurationMinutes,
            Points = model.Points,
            AudioText = model.AudioText,
            Emoji = model.Emoji,
            SortOrder = lastOrder + 1,
            IsActive = model.IsActive,
            IsDefaultTask = model.IsDefaultTask,
            CreatedAt = DateTime.UtcNow
        };

        _context.TaskTemplates.Add(task);
        await _context.SaveChangesAsync();

        return Ok(task);
    }
