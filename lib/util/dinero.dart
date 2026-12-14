/// Dinero en céntimos (igual que el sistema de escritorio). IGV 18 %.
class DineroVAMIQ {
  static const int igvPorcentajeVAMIQ = 18;

  /// 1250 -> "S/ 12.50"; 123456 -> "S/ 1,234.56"
  static String formatearVAMIQ(int centimos) {
    final negativo = centimos < 0;
    final abs = centimos.abs();
    final soles = _agruparVAMIQ(abs ~/ 100);
    final cent = (abs % 100).toString().padLeft(2, '0');
    return '${negativo ? '-' : ''}S/ $soles.$cent';
  }

  static String _agruparVAMIQ(int n) {
    final s = n.toString();
    final b = StringBuffer();
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  /// "12.5" o "12,50" -> 1250. Devuelve null si el texto no es válido.
  static int? parsearVAMIQ(String texto) {
    final t = texto.trim().replaceAll(',', '.');
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(t)) return null;
    final partes = t.split('.');
    final soles = int.parse(partes[0]);
    final cent = partes.length == 2 ? int.parse(partes[1].padRight(2, '0')) : 0;
    return soles * 100 + cent;
  }

  /// Los precios ya incluyen IGV: separa la base imponible.
  static int baseSinIgvVAMIQ(int totalConIgv) =>
      (totalConIgv * 100 / (100 + igvPorcentajeVAMIQ)).round();

  static int igvDeVAMIQ(int totalConIgv) =>
      totalConIgv - baseSinIgvVAMIQ(totalConIgv);
}
