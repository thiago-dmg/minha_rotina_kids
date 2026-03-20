import 'package:flutter/foundation.dart';

import '../data/api/api_dtos.dart';

/// Fonte única do child atual. Limpar no login e no logout.
/// Home e Settings atualizam ao buscar/criar; Home consome via ValueListenableBuilder.
final ValueNotifier<ChildDto?> currentChildNotifier = ValueNotifier<ChildDto?>(null);

void setCurrentChild(ChildDto? child) {
  currentChildNotifier.value = child;
}

void clearCurrentChild() {
  currentChildNotifier.value = null;
}
