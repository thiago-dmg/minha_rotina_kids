/**
 * Prepara os dados da migração para importação no backend C#.
 * Gera backend_import.json (um registro por usuário com tarefas e referência ao avatar)
 * e copia os áudios TTS para for_backend/storage/tts/.
 *
 * Uso: node import-for-backend.js
 * Pré-requisito: já ter rodado npm run migrate (output/auth e output/firestore e output/storage preenchidos).
 */

import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT = path.join(__dirname, 'output');
const FOR_BACKEND = path.join(__dirname, 'for_backend');

function ensureDir(dir) {
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
}

function loadJson(filePath) {
  if (!fs.existsSync(filePath)) return null;
  return JSON.parse(fs.readFileSync(filePath, 'utf8'));
}

// Normaliza uma tarefa do Firestore para o formato que o backend pode usar (title, time, points, emoji, audioUrl, sortOrder).
function normalizeTask(t, index) {
  const id = t.id ?? t.Id ?? t.taskId ?? t.TaskId ?? `t${index}`;
  const title = t.title ?? t.Title ?? t.name ?? t.Name ?? '';
  const time = t.time ?? t.Time ?? t.dueTime ?? '08:00';
  const points = t.points ?? t.Points ?? 1;
  const emoji = t.emoji ?? t.Emoji ?? t.icon ?? '⭐';
  const audioUrl = t.audioUrl ?? t.AudioUrl ?? t.audio ?? t.audioPath ?? null;
  const sortOrder = t.sortOrder ?? t.SortOrder ?? t.order ?? index;
  return { id, title, time, points, emoji, audioUrl, sortOrder };
}

function main() {
  const authPath = path.join(OUT, 'auth', 'users.json');
  const firestoreUsersPath = path.join(OUT, 'firestore', 'users.json');
  const firestoreTasksPath = path.join(OUT, 'firestore', 'tasks.json');

  const authUsers = loadJson(authPath);
  if (!Array.isArray(authUsers) || authUsers.length === 0) {
    console.error('output/auth/users.json não encontrado ou vazio. Rode npm run migrate antes.');
    process.exit(1);
  }

  const firestoreUsers = loadJson(firestoreUsersPath);
  const firestoreTasksRoot = loadJson(firestoreTasksPath);

  const byUid = new Map();
  if (Array.isArray(firestoreUsers)) {
    for (const u of firestoreUsers) {
      const uid = u.id ?? u.uid ?? u.userId;
      if (uid) byUid.set(uid, u);
    }
  }

  const importList = [];
  for (const auth of authUsers) {
    const uid = auth.uid;
    const email = auth.email || '';
    const firestoreUser = byUid.get(uid) || {};
    const childName = firestoreUser.name ?? firestoreUser.childName ?? firestoreUser.displayName ?? auth.displayName ?? 'Criança';
    const birthDate = firestoreUser.birthDate ?? firestoreUser.birthdate ?? firestoreUser.dateOfBirth ?? null;

    let tasks = [];
    if (Array.isArray(firestoreUser.tasks)) {
      tasks = firestoreUser.tasks.map((t, i) => normalizeTask(t, i));
    } else if (Array.isArray(firestoreUser.routine)) {
      tasks = firestoreUser.routine.map((t, i) => normalizeTask(t, i));
    } else if (Array.isArray(firestoreUser.data?.tasks)) {
      tasks = firestoreUser.data.tasks.map((t, i) => normalizeTask(t, i));
    }
    if (tasks.length === 0 && Array.isArray(firestoreTasksRoot)) {
      const userTasks = firestoreTasksRoot.filter((t) => (t.userId ?? t.UserId ?? t.uid) === uid);
      tasks = userTasks.map((t, i) => normalizeTask(t, i));
    }

    const avatarPath = path.join(OUT, 'storage', 'avatars', uid, 'avatar');
    const hasAvatar = fs.existsSync(avatarPath);

    importList.push({
      email,
      firebaseUid: uid,
      childName: childName.substring(0, 100),
      birthDate,
      tasks,
      hasAvatar,
      avatarSourcePath: hasAvatar ? `output/storage/avatars/${uid}/avatar` : null,
    });
  }

  ensureDir(FOR_BACKEND);
  fs.writeFileSync(
    path.join(FOR_BACKEND, 'backend_import.json'),
    JSON.stringify(importList, null, 2),
    'utf8'
  );
  console.log(`[Import] ${importList.length} usuários → for_backend/backend_import.json`);

  const ttsSource = path.join(OUT, 'storage', 'tts');
  const ttsDest = path.join(FOR_BACKEND, 'storage', 'tts');
  if (fs.existsSync(ttsSource)) {
    ensureDir(ttsDest);
    const files = fs.readdirSync(ttsSource);
    let copied = 0;
    for (const f of files) {
      const src = path.join(ttsSource, f);
      if (fs.statSync(src).isFile()) {
        fs.copyFileSync(src, path.join(ttsDest, f));
        copied++;
      }
    }
    console.log(`[Import] ${copied} arquivo(s) TTS → for_backend/storage/tts/`);
  } else {
    console.log('[Import] Pasta output/storage/tts não encontrada; pulando cópia de TTS.');
  }

  console.log('\nPróximo passo: no backend C#, importe for_backend/backend_import.json');
  console.log('e copie for_backend/storage/tts/* para wwwroot/storage/tts/');
  console.log('Veja firebase_migration/IMPORT_BACKEND.md para o passo a passo.');
}

main();
