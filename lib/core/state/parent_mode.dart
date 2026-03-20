import 'package:flutter/foundation.dart';

/// Modo da tela de tarefas: true = pai (pode editar/excluir), false = criança (só ouvir áudio).
/// Alternar pela tela de configurações ("Área dos pais").
final ValueNotifier<bool> isParentModeNotifier = ValueNotifier<bool>(false);

void setParentMode(bool value) {
  isParentModeNotifier.value = value;
}

bool get isParentMode => isParentModeNotifier.value;
