/**
 * Migração one-shot: exporta dados do Firebase (Firestore + Storage) para arquivos locais.
 * Depois você importa no seu backend e remove o Firebase.
 *
 * Uso:
 *   1. Coloque o arquivo de chave do service account em ./service-account.json
 *   2. npm install && npm run migrate
 *
 * Saída:
 *   - ./output/auth/users.json (Firebase Auth: email, uid, etc. – sem senhas)
 *   - ./output/firestore/users.json
 *   - ./output/firestore/support.json
 *   - ./output/storage/avatars/
 *   - ./output/storage/presentation/
 *   - ./output/storage/tts/
 */

import admin from 'firebase-admin';
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const OUT_DIR = path.join(__dirname, 'output');
const AUTH_OUT = path.join(OUT_DIR, 'auth');
const FIRESTORE_OUT = path.join(OUT_DIR, 'firestore');
const STORAGE_OUT = path.join(OUT_DIR, 'storage');

const serviceAccountPath = path.join(__dirname, 'service-account.json');
const firestoreOnly = process.argv.includes('--firestore-only');
const storageOnly = process.argv.includes('--storage-only');
const authOnly = process.argv.includes('--auth-only');

function ensureDir(dir) {
  if (!fs.existsSync(dir)) fs.mkdirSync(dir, { recursive: true });
}

function docToJson(doc) {
  const data = doc.data();
  if (!data) return null;
  return { id: doc.id, ...data };
}

function serializeValue(value) {
  if (value === null || value === undefined) return value;
  if (value && typeof value.toDate === 'function') return value.toDate().toISOString();
  if (value && typeof value.toMillis === 'function') return value.toMillis();
  if (Array.isArray(value)) return value.map(serializeValue);
  if (value && typeof value === 'object' && value.constructor?.name === 'Object') {
    const out = {};
    for (const k of Object.keys(value)) out[k] = serializeValue(value[k]);
    return out;
  }
  return value;
}

async function exportAuthUsers() {
  ensureDir(AUTH_OUT);
  const list = [];
  let pageToken;
  let result;
  do {
    result = await admin.auth().listUsers(1000, pageToken);
    for (const user of result.users) {
      list.push({
        uid: user.uid,
        email: user.email || null,
        displayName: user.displayName || null,
        photoURL: user.photoURL || null,
        emailVerified: user.emailVerified,
        creationTime: user.metadata.creationTime,
        lastSignInTime: user.metadata.lastSignInTime || null,
        providerData: user.providerData.map((p) => ({
          providerId: p.providerId,
          email: p.email || null,
          displayName: p.displayName || null,
        })),
      });
    }
    pageToken = result.pageToken;
  } while (pageToken);
  fs.writeFileSync(path.join(AUTH_OUT, 'users.json'), JSON.stringify(list, null, 2), 'utf8');
  console.log(`[Auth] ${list.length} usuário(s) → output/auth/users.json (sem senhas; use "Esqueci a senha" no novo app)`);
}

async function exportFirestore(db) {
  ensureDir(FIRESTORE_OUT);

  const usersSnap = await db.collection('users').get();
  const users = [];
  for (const doc of usersSnap.docs) {
    const obj = docToJson(doc);
    if (!obj) continue;
    const serialized = serializeValue(obj);
    if (!serialized) continue;
    // Exportar subcoleções (ex.: tasks, routine) para trazer tarefas por usuário
    try {
      const subcollections = await doc.ref.listCollections();
      for (const subcol of subcollections) {
        const subSnap = await subcol.get();
        const subDocs = subSnap.docs.map((d) => serializeValue(docToJson(d))).filter(Boolean);
        serialized[subcol.id] = subDocs;
        if (subDocs.length > 0) {
          console.log(`[Firestore] users/${doc.id}/${subcol.id}: ${subDocs.length} doc(s)`);
        }
      }
    } catch (err) {
      console.warn(`[Firestore] users/${doc.id} subcollections:`, err.message);
    }
    users.push(serialized);
  }
  fs.writeFileSync(path.join(FIRESTORE_OUT, 'users.json'), JSON.stringify(users, null, 2), 'utf8');
  console.log(`[Firestore] users: ${users.length} documentos → output/firestore/users.json`);

  // Coleção "tasks" na raiz (caso o app guarde tarefas assim, com campo userId)
  try {
    const tasksSnap = await db.collection('tasks').get();
    if (tasksSnap.size > 0) {
      const tasks = tasksSnap.docs.map((doc) => {
        const obj = docToJson(doc);
        return obj ? serializeValue(obj) : null;
      }).filter(Boolean);
      fs.writeFileSync(path.join(FIRESTORE_OUT, 'tasks.json'), JSON.stringify(tasks, null, 2), 'utf8');
      console.log(`[Firestore] tasks: ${tasks.length} documentos → output/firestore/tasks.json`);
    }
  } catch (_) {}

  const supportSnap = await db.collection('support').get();
  const support = supportSnap.docs.map((doc) => {
    const obj = docToJson(doc);
    return obj ? serializeValue(obj) : null;
  }).filter(Boolean);
  fs.writeFileSync(path.join(FIRESTORE_OUT, 'support.json'), JSON.stringify(support, null, 2), 'utf8');
  console.log(`[Firestore] support: ${support.length} documentos → output/firestore/support.json`);
}

async function exportStorage(bucket) {
  const prefixes = ['avatars/', 'presentation/', 'tts/'];
  for (const prefix of prefixes) {
    const [files] = await bucket.getFiles({ prefix });
    const localDir = path.join(STORAGE_OUT, prefix.replace(/\/$/, ''));
    ensureDir(localDir);
    for (const file of files) {
      const name = file.name.slice(prefix.length);
      if (!name) continue;
      const destPath = path.join(localDir, name.replace(/\//g, path.sep));
      ensureDir(path.dirname(destPath));
      await file.download({ destination: destPath });
      console.log(`[Storage] ${file.name} → output/storage/${prefix}${name}`);
    }
    console.log(`[Storage] ${prefix}: ${files.length} arquivo(s)`);
  }
}

async function main() {
  if (!fs.existsSync(serviceAccountPath)) {
    console.error('Crie o arquivo service-account.json na pasta firebase_migration.');
    console.error('No Console do Firebase: Projeto → Configurações → Contas de serviço → Gerar nova chave.');
    process.exit(1);
  }

  const serviceAccount = JSON.parse(fs.readFileSync(serviceAccountPath, 'utf8'));
  const storageBucket = 'minha-rotina-kids.firebasestorage.app';
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
    storageBucket,
  });
  const db = admin.firestore();
  const bucket = admin.storage().bucket();

  try {
    if (authOnly) {
      await exportAuthUsers();
    } else if (!storageOnly) {
      await exportAuthUsers();
      await exportFirestore(db);
    }
    if (!firestoreOnly && !authOnly) {
      try {
        await exportStorage(bucket);
      } catch (err) {
        if (err.code === 404 || (err.message && err.message.includes('does not exist'))) {
          console.log('\n[Storage] Bucket não existe ou não foi criado neste projeto. Firestore já foi exportado.');
          console.log('Se você usa Storage em outro bucket, configure no Console do Firebase e rode com --storage-only.');
        } else {
          throw err;
        }
      }
    }
    console.log('\nMigração concluída. Dados em:', OUT_DIR);
  } finally {
    await admin.app().delete();
  }
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
