# API de Tarefas – contrato (já implementado no backend)

O **backend já implementa** estes endpoints no `ChildTasksController`. Este doc descreve o contrato que o app Flutter consome e que está refletido na collection Postman em `docs/postman/`.

---

## Base

- **Controller:** `ChildTasksController` — rota `api/v1/children/{childId}/tasks`
- **Autenticação:** Bearer (JWT) quando aplicável.

---

## GET `day/{date}` — tarefas do dia (ciclo diário)

- **Rota:** `GET /api/v1/children/{childId}/tasks/day/{date}` (ex.: `day/2026-02-22`)
- **Backend:** `[HttpGet("day/{date}")]` com `DateOnly date`; devolve tarefas ativas e, para cada uma, `isCompleted` conforme `TaskCompletions` naquela data.

Resposta (exemplo): `date`, `totalTasks`, `completedCount`, `points`, `tasks` (cada item com `isCompleted`). O app espera o campo como `completed`; se o backend devolver `isCompleted`, o DTO do app já mapeia os dois nomes.

---

## POST `{taskId}/complete` — concluir tarefa no dia

- **Rota:** `POST /api/v1/children/{childId}/tasks/{taskId}/complete`
- **Body:** `{ "date": "yyyy-MM-dd" }` (ou omitido = hoje)
- **Backend:** `[HttpPost("{taskId:guid}/complete")]` com `CompleteTaskViewModel`; grava em `TaskCompletions` (ChildId, TaskTemplateId, Date); retorna 409 se já concluída naquele dia.

---

## Demais endpoints (também no backend)

- **POST** `/` — criar tarefa
- **GET** `/` — listar tarefas do child
- **GET** `/{taskId}` — tarefa por id
- **PUT** `/{taskId}` — atualizar tarefa
- **DELETE** `/{taskId}` — soft delete (IsActive = false)

A collection **MinhaRotinaApi.postman_collection.json** em `docs/postman/` é a referência atualizada da API (espelho do que o backend/Swagger expõe). Não é necessário implementar nada novo no backend para tarefas.
