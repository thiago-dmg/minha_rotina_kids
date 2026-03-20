// =============================================================================
// BACKEND: adicionar IsDefaultReward (igual IsDefaultTask nas tarefas)
// Copie cada trecho para o arquivo correspondente no projeto MinhaRotina.Api
// =============================================================================

// --- 1) Model RewardTemplate (ex.: MinhaRotina.Api/Model/RewardTemplate.cs) ---
// Adicione a propriedade:
//     public bool IsDefaultReward { get; set; }

// --- 2) CreateRewardViewModel (ex.: ViewModels/Rewards/CreateRewardViewModel.cs) ---
// Adicione a propriedade:
//     public bool IsDefaultReward { get; set; }

// --- 3) UpdateRewardViewModel (ex.: ViewModels/Rewards/UpdateRewardViewModel.cs) ---
// Adicione a propriedade:
//     public bool IsDefaultReward { get; set; }

// --- 4) Migration: adicione coluna IsDefaultReward na tabela RewardTemplates ---
// No Package Manager Console: Add-Migration AddIsDefaultRewardToRewardTemplate
// Conteúdo da migration (Up):
//     AddColumn("dbo.RewardTemplates", "IsDefaultReward", c => c.Boolean(nullable: false, defaultValue: false));

// --- 5) ChildRewardsController - alterações abaixo ---

// CREATE: incluir IsDefaultReward ao criar
/*
        var reward = new RewardTemplate
        {
            ChildId = childId,
            Title = model.Title,
            CostPoints = model.CostPoints,
            Emoji = model.Emoji,
            IsDefaultReward = model.IsDefaultReward,
            CreatedAt = DateTime.UtcNow
        };
*/

// UPDATE: incluir IsDefaultReward ao atualizar
/*
        reward.Title = model.Title;
        reward.CostPoints = model.CostPoints;
        reward.Emoji = model.Emoji;
        reward.IsActive = model.IsActive;
        reward.IsDefaultReward = model.IsDefaultReward;
        reward.UpdatedAt = DateTime.UtcNow;
*/

// GET All e GET By Id: a serialização JSON já incluirá IsDefaultReward se a propriedade existir no model.
// Garanta que o retorno de GetAll e GetById use o entity RewardTemplate (ou DTO) que tenha IsDefaultReward.
