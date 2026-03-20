# Migração Firebase → sair 100% do Firebase

Script **one-shot** para exportar todos os dados do seu projeto Firebase (Firestore + Storage) e depois desligar o Firebase de vez. O app Minha Rotina Kids continua usando **apenas** sua própria autenticação e backend.

## O que é exportado

| Origem (Firebase) | Saída local |
|-------------------|-------------|
| **Auth** (usuários de login) | `output/auth/users.json` (email, uid, displayName, etc. – **sem senhas**) |
| Firestore `users` | `output/firestore/users.json` |
| Firestore `support` | `output/firestore/support.json` |
| Storage `avatars/` | `output/storage/avatars/` |
| Storage `presentation/` | `output/storage/presentation/` |
| Storage `tts/` | `output/storage/tts/` |

**Senhas:** o Firebase não permite exportar senhas. No seu backend, importe os emails de `output/auth/users.json` e use o fluxo "Esqueci a senha" ou envie um link para cada usuário definir a primeira senha.

Timestamps do Firestore são convertidos para ISO (string). Depois você importa esses JSONs e arquivos no seu backend (ex.: C# / SQL / seu storage).

## Passos

### 1. Chave do Service Account (só para este script)

1. Abra o [Console do Firebase](https://console.firebase.google.com/) e selecione o projeto.
2. **Configurações do projeto** (ícone de engrenagem) → **Contas de serviço**.
3. Em **Firebase Admin SDK**, clique em **Gerar nova chave privada**.
4. Salve o JSON baixado como `firebase_migration/service-account.json`.

**Segurança:** esse arquivo dá acesso total ao projeto. Não commite no Git (já está no `.gitignore`). Use só na sua máquina para rodar a migração e depois pode apagar.

### 2. Rodar a migração

```bash
cd firebase_migration
npm install
npm run migrate
```

- Só Firestore: `npm run export-firestore`
- Só Storage: `npm run export-storage`

### 3. Importar no seu backend

- **Auth:** use `output/auth/users.json` para criar os usuários no seu sistema (email, nome, etc.). As senhas não vêm do Firebase; cada pessoa usa "Esqueci a senha" no novo app ou você envia um link para definir a primeira senha.
- **users / support:** use os JSONs em `output/firestore/` para popular suas tabelas ou APIs (ex.: endpoints de import no C#).
- **Arquivos:** copie o conteúdo de `output/storage/` para o seu storage (servidor, S3, ou API que recebe upload). Ajuste as URLs no banco (ex.: `avatarUrl`) para apontar para o novo lugar.

#### Para o app mostrar avatar, tarefas e pontos após o login (contas migradas)

O app chama **GET /api/v1/children/me** após o login e usa o **child** retornado para tudo: avatar na Home, tarefas (GET /children/{childId}/tasks/day/...), pontos (GET /children/{childId}/rewards/points). Se esse endpoint retornar vazio ou 404, a Home fica sem avatar e as telas de tarefas/pontos vazias.

**O que o backend precisa garantir:**

1. **Vínculo Parent → Child**  
   Para cada pai migrado (email em `output/auth/users.json`), o backend deve ter **um registro Child** com `ParentUserId` = Id do ParentUser (o GUID da tabela ParentUsers). O app não usa Firebase UID; usa o JWT do login, que contém o Id do pai na sua base. Se o Child foi importado do Firestore `users` (documento por usuário), é preciso **ligar** cada Child ao ParentUser correto, por exemplo pelo **email** ou por uma tabela de mapeamento `firebase_uid → parent_user_id`.

2. **Avatar**  
   - Os arquivos estão em `output/storage/avatars/{firebaseUid}/avatar` (sem extensão).  
   - No backend, ou você copia cada `output/storage/avatars/{firebaseUid}/` para o path que o seu storage usa (ex.: `wwwroot/storage/avatars/{parentUserId}/avatar`), ou você serve os avatares ainda pelo Firebase UID e grava no Child o `avatarUrl` que aponta para esse path (ex.: `/storage/avatars/{firebaseUid}/avatar`).  
   - O importante: **GET /children/me** deve devolver o Child com **avatarUrl** preenchido (path relativo ou URL absoluta) para o avatar que o usuário tinha no Firebase.

3. **Tarefas e pontos**  
   Tarefas e pontos no app vêm de **GET /children/{childId}/tasks** (e tasks/day, complete, etc.) e **GET /children/{childId}/rewards/points**. O `childId` é o Id do Child retornado em **GET /children/me**. Portanto, após importar os pais e os filhos, é preciso importar também **tarefas** e **recompensas/saldo de pontos** do Firestore (ou da origem que o app antigo usava) e associá-las ao **Child.Id** (novo id no seu backend), não ao Firebase UID.

**Resumo:** para o usuário migrado fazer login e ver avatar, tarefas e pontos, o backend deve (a) devolver um Child em GET /children/me para o ParentUser logado, (b) preencher `avatarUrl` desse Child de acordo com onde o avatar está no seu storage, e (c) ter tarefas e pontos vinculados a esse Child.Id.

#### Script de importação para o backend

Depois de rodar a migração, use o script que gera os dados prontos para o backend e copia os sons TTS:

```bash
npm run import-for-backend
```

Isso gera **for_backend/backend_import.json** (um registro por usuário: email, firebaseUid, childName, tasks, hasAvatar, avatarSourcePath) e copia os MP3 para **for_backend/storage/tts/**.

Guia completo (como importar Child, avatar, tarefas e TTS no C#): **[IMPORT_BACKEND.md](./IMPORT_BACKEND.md)**.

### 4. Desligar o Firebase

Depois de conferir que os dados estão no seu backend e o app funciona sem Firebase:

1. Remova este diretório `firebase_migration` se quiser (ou guarde só o README).
2. No projeto Flutter não há dependência de Firebase; ele já está 100% sem Firebase.

## Estrutura esperada no Firestore

- **users:** documentos como você já tem.
- **support:** documentos com `name`, `email`, `message`, `userId` (string ou null), `createdAt` (Timestamp). O script converte `createdAt` para string ISO no JSON.

Nenhuma alteração é feita no Firebase; o script só **lê** e grava em disco local.
