# Enviar o app para a Play Store (modo de teste)

## 1. Gerar o keystore (só na primeira vez)

No terminal, na pasta **android** do projeto:

```bash
keytool -genkey -v -keystore upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

- Responda às perguntas (nome, organização, etc.).
- Defina uma **senha** para o keystore e para a key (guarde com segurança).
- O arquivo `upload-keystore.jks` será criado na pasta `android/`.

## 2. Configurar assinatura

1. Na pasta **android**, crie o arquivo `key.properties` (copie de `key.properties.example`).
2. Preencha com os dados do seu keystore:

```properties
storePassword=SUA_SENHA_DO_KEYSTORE
keyPassword=SUA_SENHA_DA_KEY
keyAlias=upload
storeFile=upload-keystore.jks
```

O `storeFile` é o caminho do `.jks` em relação à pasta **android** (ex.: `upload-keystore.jks` se o arquivo estiver em `android/upload-keystore.jks`).

## 3. Gerar o App Bundle (AAB)

Na **raiz do projeto** (minha_rotina_kids):

```bash
flutter clean
flutter pub get
flutter build appbundle --release
```

O arquivo gerado fica em:

**build/app/outputs/bundle/release/app-release.aab**

## 4. Subir na Play Console (modo de teste)

1. Acesse [Google Play Console](https://play.google.com/console).
2. Crie ou abra o app **Minha Rotina Kids**.
3. No menu, vá em **Testar** → **Testes internos** (ou **Testes fechados**).
4. Crie uma nova versão e faça o **upload** do arquivo `app-release.aab`.
5. Preencha as notas da versão e envie para revisão.

Na primeira vez, o Google pode pedir para ativar **Play App Signing**. Use a mesma key (upload) que você configurou no `key.properties` como chave de upload.

## Sem key.properties (só para testar o build)

Se você ainda não tiver o keystore, pode gerar o AAB assinado com a chave de **debug** (não use para produção):

```bash
flutter build appbundle --release
```

O AAB será gerado; a Play Store pode aceitar para testes internos na primeira vez e depois solicitar o cadastro da chave de upload.

## Versão do app

A versão está em **pubspec.yaml**: `version: 1.0.0+1` (1.0.0 é o versionName, 1 é o versionCode). Para cada novo envio, aumente o versionCode (ex.: 1.0.0+2).
