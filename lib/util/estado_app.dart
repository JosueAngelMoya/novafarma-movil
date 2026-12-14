import 'package:flutter/material.dart';

/// Estado global mínimo: tema y aviso de "los datos cambiaron".
class EstadoAppVAMIQ {
  static final ValueNotifier<ThemeMode> temaVAMIQ =
      ValueNotifier<ThemeMode>(ThemeMode.light);
  static final ValueNotifier<int> cambiosVAMIQ = ValueNotifier<int>(0);

  static void notificarCambioVAMIQ() => cambiosVAMIQ.value++;
}
