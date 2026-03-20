# Correção do erro 500 ao criar criança sem data

## Causa

O app Flutter envia **multipart/form-data** e **sempre** envia o campo `BirthDate`. Quando o usuário não informa data, o valor é **string vazia** (`""`). O model binder do ASP.NET Core não converte `""` para `DateOnly?` e pode lançar exceção → **500**.

## Solução

Receber `BirthDate` como **string** no ViewModel e fazer o parse manual no controller (string vazia → `null`).

---

## 1. RegisterViewModel

Troque `DateOnly?` por **string**:

```csharp
using System.ComponentModel.DataAnnotations;

namespace MinhaRotina.Api.ViewModels.Children;

public class RegisterViewModel
{
    public string Name { get; set; } = string.Empty;

    /// <summary>
    /// yyyy-MM-dd ou vazio. O controller converte para DateOnly? (vazio = null).
    /// </summary>
    public string? BirthDate { get; set; }
}
```

---

## 2. ChildrenController

**2.1** Adicione o `using` no topo (se ainda não tiver):

```csharp
using System.Globalization;
```

**2.2** Adicione este método **privado** na classe (por exemplo antes de `SaveAvatar`):

```csharp
private static DateOnly? ParseBirthDate(string? value)
{
    if (string.IsNullOrWhiteSpace(value))
        return null;
    if (DateOnly.TryParse(value.Trim(), CultureInfo.InvariantCulture, DateTimeStyles.None, out var parsed))
        return parsed;
    return null;
}
```

**2.3** No **Create**, use o parse ao montar o `Child`:

```csharp
var avatarUrl = await SaveAvatar(avatar, parentId);

var birthDate = ParseBirthDate(model.BirthDate);

var child = new Child
{
    ParentUserId = parentId,
    Name = model.Name,
    BirthDate = birthDate,
    AvatarUrl = avatarUrl,
    CreatedAt = DateTime.UtcNow
};
```

**2.4** No **Update**, use o parse e só altere quando tiver valor:

```csharp
child.Name = model.Name;

var birthDate = ParseBirthDate(model.BirthDate);
if (birthDate.HasValue)
    child.BirthDate = birthDate.Value;

if (avatar != null)
    child.AvatarUrl = await SaveAvatar(avatar, parentId);
```

---

## 3. Entidade Child

Mantenha **`DateOnly? BirthDate`** (nullable). Não é necessário alterar.

---

## Resumo

| Onde              | Antes (erro 500) | Depois                         |
|-------------------|------------------|--------------------------------|
| RegisterViewModel | `DateOnly? BirthDate` | `string? BirthDate`           |
| Controller Create | `model.BirthDate`    | `ParseBirthDate(model.BirthDate)` |
| Controller Update | `model.BirthDate.HasValue` | `ParseBirthDate(model.BirthDate)` e `if (birthDate.HasValue)` |

Com isso, enviar `BirthDate` vazio no form deixa o valor como **null** no banco e evita o 500.
