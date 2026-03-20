# Importar dados migrados no backend C#

Este guia explica como fazer os **usuários migrados** voltarem a ver **avatar**, **tarefas** e **sons (TTS)** no app.

## 1. Gerar os arquivos de importação

Na pasta da migração:

```bash
cd firebase_migration
node import-for-backend.js
```

Isso gera:

- **for_backend/backend_import.json** – um objeto por usuário com: `email`, `firebaseUid`, `childName`, `birthDate`, `tasks[]`, `hasAvatar`, `avatarSourcePath`.
- **for_backend/storage/tts/** – cópia de todos os MP3 de `output/storage/tts/` (narrações das tarefas).

## 2. Garantir que os pais existem no backend

Cada linha de `backend_import.json` tem um `email`. No seu banco, cada um desses emails deve ter um **ParentUser** (o mesmo que você já criou ao importar `output/auth/users.json`). O JWT do login usa o **Id** (GUID) desse ParentUser.

## 3. No backend C#: importar Child, avatar, tarefas e TTS

### 3.1 Copiar os áudios TTS para o servidor

Copie **todo** o conteúdo de `for_backend/storage/tts/` para o **wwwroot** da sua API, por exemplo:

`wwwroot/storage/tts/`

Assim, URLs como `/storage/tts/0a73b7538654d7b5cd0898d76070e661.mp3` passam a funcionar. O app e as tarefas que tiverem `audioUrl` nesse formato continuarão tocando os sons migrados.

### 3.2 Processar backend_import.json

Para cada item em `backend_import.json`:

1. **Localizar o pai:** busque `ParentUser` pelo `email` (ou por uma tabela de mapeamento `firebase_uid → ParentUser.Id`).
2. **Criar ou atualizar o Child:**
   - `ParentUserId` = Id do ParentUser encontrado
   - `Name` = `childName` do JSON (ou um padrão se vazio)
   - `BirthDate` = `birthDate` do JSON, se tiver
   - `AvatarUrl` = definir no passo seguinte
3. **Avatar:** se `hasAvatar` for true:
   - O arquivo está em `firebase_migration/output/storage/avatars/{firebaseUid}/avatar` (sem extensão).
   - Copie esse arquivo para o path que sua API usa para avatares, por exemplo:  
     `wwwroot/storage/avatars/{ParentUser.Id}/avatar`
   - Defina no Child: `AvatarUrl = "/storage/avatars/{ParentUser.Id}/avatar"`.
4. **Tarefas:** para cada elemento em `tasks[]`:
   - Crie o registro de tarefa vinculado ao **Child.Id** (o Id do Child que você acabou de criar/obter).
   - Campos sugeridos: `Title`, `Time`, `Points`, `Emoji`, `SortOrder`, e se existir no modelo: `AudioUrl` (ex.: `/storage/tts/{hash}.mp3` quando o item tiver `audioUrl` no JSON).
   - O app espera tarefas com estrutura compatível com o que a API já retorna em GET /children/{childId}/tasks (ex.: id, title, time, points, emoji, audioUrl, sortOrder).

### 3.3 Exemplo de estrutura de backend_import.json

Cada elemento tem esta forma:

```json
{
  "email": "usuario@email.com",
  "firebaseUid": "3eeOvfhLlMbpGXfcTjlLg2SwzPW2",
  "childName": "Maria",
  "birthDate": "2018-05-10",
  "tasks": [
    { "id": "t1", "title": "Acordar", "time": "07:00", "points": 1, "emoji": "☀️", "audioUrl": "/storage/tts/0a73b7538654d7b5cd0898d76070e661.mp3", "sortOrder": 1 }
  ],
  "hasAvatar": true,
  "avatarSourcePath": "output/storage/avatars/3eeOvfhLlMbpGXfcTjlLg2SwzPW2/avatar"
}
```

- **avatarSourcePath** é o caminho relativo à pasta da migração; use-o para abrir o arquivo e copiar para `wwwroot/storage/avatars/{ParentUser.Id}/avatar`.
- **audioUrl** nas tarefas pode ser path relativo (`/storage/tts/xxx.mp3`); o app monta a URL completa com a base da API.

## 4. Reexportar o Firestore se users.json estiver vazio

Se `output/firestore/users.json` estiver vazio, as tarefas e o nome da criança não foram exportados. Nesse caso:

1. Rode de novo a migração (o script agora exporta também as **subcoleções** de cada documento em `users`, por exemplo `tasks` ou `routine`):
   ```bash
   npm run migrate
   ```
2. Depois rode de novo:
   ```bash
   node import-for-backend.js
   ```

No Firebase Console, confira em qual coleção (ou subcoleção de `users`) estão as tarefas e o nome da criança; se for outro nome (ex.: `routine` em vez de `tasks`), podemos ajustar o script para ler esse campo.

## 5. Resumo do fluxo

| Onde está (após migração) | O que fazer no backend |
|---------------------------|-------------------------|
| `output/auth/users.json` | Já usado para criar ParentUsers (emails). |
| `for_backend/backend_import.json` | Para cada email: achar ParentUser, criar Child, copiar avatar, criar tarefas com audioUrl. |
| `output/storage/avatars/{uid}/avatar` | Copiar para `wwwroot/storage/avatars/{parentUserId}/avatar`. |
| `for_backend/storage/tts/*.mp3` | Copiar para `wwwroot/storage/tts/`. |

Assim, os usuários migrados passam a ter de volta **avatar**, **tarefas** e **sons** no app.
