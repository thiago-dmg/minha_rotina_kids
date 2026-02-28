# Minha Rotina Kids

App Flutter de rotina para crianças, com arquitetura limpa preparada para integração com backend C#.

## Estrutura do projeto

```
lib/
├── core/
│   ├── theme/          # Material 3
│   ├── constants/      # Rotas e constantes
│   ├── navigation/     # Rotas nomeadas
│   └── data/           # Mock services + contratos de repositórios
├── features/
│   ├── auth/           # login, register, forgot_password
│   ├── children/       # list_children, create_child
│   ├── tasks/
│   ├── rewards/
│   ├── settings/
│   ├── home/
│   └── splash/
└── main.dart
```

## Pré-requisitos

- Flutter SDK (canal estável)
- Dart 3.5+

## Como rodar

1. Abra a pasta do projeto em um terminal onde o Flutter está no PATH.

2. Se as pastas `android/` e `ios/` ainda não existirem, gere a estrutura de plataforma:
   ```bash
   flutter create . --project-name minha_rotina_kids
   ```
   (O Flutter não sobrescreve `lib/` se já existir.)

3. Instale dependências e execute:
   ```bash
   flutter pub get
   flutter run
   ```

## Integração com backend C# (futuro)

- Os **repositórios** em `lib/core/data/repositories/` definem os contratos (AuthRepository, ChildrenRepository, etc.).
- Crie implementações que usem `http` ou `dio` para chamar sua API C#.
- Substitua os **Mock*Service** nas telas pelas implementações dos repositórios (ou injeção de dependência).

## Navegação

- **Splash** → Login  
- **Login** → Home (ou Register / Forgot password)  
- **Home** → Crianças, Tarefas, Recompensas, Configurações  

Rotas centralizadas em `lib/core/constants/app_routes.dart`.
