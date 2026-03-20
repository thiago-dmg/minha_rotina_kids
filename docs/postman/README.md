# Collection Postman – Minha Rotina API

Esta pasta contém a **collection Postman atualizada** da API do backend. Ela reflete o que o backend já expõe (incluindo Swagger); não é necessário implementar nada novo no backend.

## Conteúdo

- **`MinhaRotinaApi.postman_collection.json`** — Collection com Auth, Parent, Child, TaskTemplate (incl. **Get Tasks By Day** e **Complete Task (Daily)**), Rewards, History, Message, Daily Mood, Support.

## Como usar

1. **Importar no Postman**  
   Import → escolha `MinhaRotinaApi.postman_collection.json`.

2. **Variável `baseUrl`**  
   Crie um Environment com `baseUrl` (ex.: `http://localhost:5170`). As URLs da collection usam `{{baseUrl}}`.

3. **Token**  
   Use **Auth > Login**; copie o `token` da resposta e use nas requisições que pedem Bearer (ou defina a variável `token` no environment).

4. **IDs**  
   Substitua `childId`, `taskId`, etc. pelos IDs reais (ou use variáveis de ambiente).

## Tarefas (ciclo diário)

O backend já implementa:

- **GET** `{{baseUrl}}/api/v1/children/{childId}/tasks/day/{date}` — Tarefas do dia com conclusão por data.
- **POST** `{{baseUrl}}/api/v1/children/{childId}/tasks/{taskId}/complete` — Body: `{ "date": "yyyy-MM-dd" }`.

Quando atualizar a API no backend, exporte de novo a collection (ou o Swagger) e substitua o JSON nesta pasta para manter o repositório em sync.
