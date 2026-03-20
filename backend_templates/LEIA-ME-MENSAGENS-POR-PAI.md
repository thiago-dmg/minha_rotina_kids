# Mensagens do dia por pai (correção produção)

## Problema
Mensagens eram **globais**: a mensagem "teste" criada em uma conta aparecia para **todos** os usuários.

## Solução
Cada pai vê **apenas as próprias mensagens**. No backend foi adicionado `ParentUserId` em `MessageTemplate` e todos os endpoints filtram por esse valor.

---

## Passos no backend (C# / MinhaRotina.Api)

### 1. Entidade `MessageTemplate`
Adicione a propriedade:

```csharp
public Guid? ParentUserId { get; set; }
```

(Opcional: relacionamento `public ParentUser? Parent { get; set; }` se tiver a entidade.)

### 2. Migration
Crie e aplique uma migration que adicione a coluna:

```bash
dotnet ef migrations add AddParentUserIdToMessageTemplates
dotnet ef database update
```

Na migration, algo como:

```csharp
migrationBuilder.AddColumn<Guid>(
    name: "ParentUserId",
    table: "MessageTemplates",
    nullable: true);
```

**Mensagens já existentes:** ficarão com `ParentUserId = null`. Com o novo filtro, **não aparecerão para ninguém**. Se quiser que algumas continuem visíveis para um pai específico, rode um UPDATE manual atribuindo o `ParentId` desejado.

### 3. Controller
Substitua o conteúdo do `MessagesController` pelo arquivo **`MessagesController_ScopedByParent.cs`** deste mesmo diretório.

O controller passa a:
- Obter `ParentId` do token JWT (`User.FindFirst("ParentId")`).
- Em **Create**: setar `message.ParentUserId = parentId`.
- Em **GetAll**, **GetById**, **Update**, **Delete**: filtrar `Where(x => x.ParentUserId == parentId)`.
- Incluir endpoints **GET** `messages/random` e **GET** `messages/next?currentId=...` também filtrados por pai.

### 4. App Flutter
O app já foi ajustado para chamar:
- `GET /messages/random`
- `GET /messages/next?currentId=...`

(antes usava `/message/random` e `/message/next`.)

Nenhuma outra alteração no Flutter é necessária.

---

## Comportamento após a correção
- Cada pai vê só as mensagens que **ele** criou.
- Ao criar a primeira criança / usar mensagens pela primeira vez, o app chama `ensureDefaultMessages()` e cria as 5 mensagens padrão (versículos) **para aquele pai**.
- A mensagem "teste" (ou qualquer outra de outra conta) **não** aparece mais para outros usuários.
