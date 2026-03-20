# Backend: BirthDate opcional

**BirthDate** é um campo **opcional**. A API não infere nem gera data automaticamente.

## Regras da API

1. **Se o cliente enviar BirthDate** → salvar a data normalmente.
2. **Se o cliente NÃO enviar BirthDate** → não inferir nenhuma data; salvar como **null**.
3. A API **não** deve gerar data automaticamente.

## Formato

- **Envio/recebimento:** ISO `yyyy-MM-dd` (ex: `2020-05-10`).
- O front-end pode exibir em formato brasileiro (dd/MM/yyyy) e converter para `yyyy-MM-dd` ao enviar.

## Exemplos de comportamento

**Enviar com data:**
```json
{
  "name": "Lucas",
  "birthDate": "2020-05-10"
}
```
→ BirthDate é salvo no banco.

**Enviar sem data:**
```json
{
  "name": "Lucas"
}
```
→ BirthDate fica **null** no banco.

## Ajustes no backend

- **RegisterViewModel:** `BirthDate` definido como `DateOnly?`.
- **Entidade Child:** `BirthDate` alterado para `DateOnly?` para permitir null no banco.
- **ChildrenController (Create):** usar apenas `BirthDate = model.BirthDate` (sem fallback com `DateOnly.FromDateTime(DateTime.UtcNow)`).

## PUT (Update)

No update, a data só deve ser alterada quando o cliente enviar valor; caso contrário, manter a data atual do filho (ex.: `if (model.BirthDate.HasValue) child.BirthDate = model.BirthDate.Value`).
