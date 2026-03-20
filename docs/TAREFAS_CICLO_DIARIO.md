# Tarefas: ciclo diário (novo dia = nada riscado)

## Comportamento esperado

- **Dia 13:** usuário tem 10 tarefas e completa 9 → na tela aparecem 9 riscadas, 1 pendente.
- **Dia 14:** ao abrir a tela do filho, deve ver as **10 tarefas sem riscar** (novo ciclo do dia).

Ou seja: a conclusão é **por dia**. No dia seguinte tudo “reseta” para o estado “nada concluído” até o usuário ir concluindo de novo.

---

## O que o app já faz (correto)

1. **Carregar tarefas do dia**  
   Sempre chama `GET /children/{childId}/tasks/day/{date}` com a **data de hoje** (`DateTime.now()` → `yyyy-MM-dd`).  
   A tela de tarefas usa só esse endpoint; não mostra “ontem” nem outro dia.

2. **Marcar como concluída**  
   Ao concluir uma tarefa, chama `POST /children/{childId}/tasks/{taskId}/complete` com body `{ "date": "yyyy-MM-dd" }` (data de hoje).

3. **Riscar na UI**  
   O app mostra a tarefa riscada quando o backend devolve `completed: true` para essa tarefa na resposta de **tasks/day/{date}**.

Ou seja: o app já está preparado para ciclo diário. Quem define se “novo dia = nada riscado” é o **backend**.

---

## O que o backend precisa fazer

### 1. Armazenar conclusão por dia

- Cada conclusão deve ser guardada com **data** (ex.: tabela `TaskCompletions` com `TaskTemplateId`, `ChildId`, `CompletedAt` ou `Date`).
- Ao receber `POST .../tasks/{taskId}/complete` com `date`, gravar um registro para aquela tarefa naquela **data** (e child).

### 2. GET `/children/{childId}/tasks/day/{date}`

A resposta deve:

- Trazer a lista de **tarefas ativas** do child (templates).
- Para **cada** tarefa, definir `completed: true` **somente** se existir conclusão **nessa data** (ex.: registro em `TaskCompletions` com `CompletedAt` naquele dia).
- Para o dia 14, se não houver nenhuma conclusão no dia 14, **todas** as tarefas devem vir com `completed: false`.

Exemplo de lógica (pseudocódigo):

```
tasks = TaskTemplates do child (ativas)
date = data do parâmetro (ex.: 2025-03-14)
completionIdsNoDia = TaskCompletions onde ChildId = child e CompletedAt está entre 00:00 e 23:59:59 de date

Para cada task em tasks:
  task.completed = (task.Id existe em completionIdsNoDia)
```

Assim, ao abrir no dia 14, o app recebe as 10 tarefas com `completed: false` e **nada aparece riscado**.

---

## Resumo

| Camada   | Contempla ciclo diário? |
|----------|--------------------------|
| **App**  | Sim. Sempre usa data do dia ao carregar e ao completar; o riscado vem do `completed` que o backend envia. |
| **Backend** | Só se o endpoint **GET tasks/day/{date}** devolver `completed` por tarefa **em função da data** (conclusões só daquele dia). |

Se no backend a conclusão já for armazenada por data (ex.: `TaskCompletions.CompletedAt`) e o endpoint **tasks/day** já preencher o `completed` de cada tarefa com base nessa data, então **o sistema já contempla** o comportamento desejado. Caso contrário, é preciso ajustar esse endpoint (e, se necessário, o POST de complete) para que o ciclo seja diário.

---

## Referência rápida da API (para Swagger / Postman)

- **GET** `/api/v1/children/{childId}/tasks/day/{date}` — Tarefas do dia com `completed` por tarefa (date = yyyy-MM-dd).
- **POST** `/api/v1/children/{childId}/tasks/{taskId}/complete` — Body: `{ "date": "yyyy-MM-dd" }`. Marca a tarefa como concluída naquele dia.

A collection Postman está em **`docs/postman/`**; use o request "Get Tasks By Day" e "Complete Task (Daily)".
