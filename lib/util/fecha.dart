/// Fechas: se guardan como texto ISO "yyyy-MM-dd" y se muestran "dd/MM/yyyy".
class FechaVAMIQ {
  static String _dos(int n) => n.toString().padLeft(2, '0');

  static String aIsoVAMIQ(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${_dos(d.month)}-${_dos(d.day)}';

  static String aIsoHoraVAMIQ(DateTime d) =>
      '${aIsoVAMIQ(d)}T${_dos(d.hour)}:${_dos(d.minute)}:${_dos(d.second)}';

  /// "2026-12-31" -> "31/12/2026"
  static String mostrarVAMIQ(String iso) {
    if (iso.length < 10) return iso;
    return '${iso.substring(8, 10)}/${iso.substring(5, 7)}/${iso.substring(0, 4)}';
  }

  /// "2026-12-13T20:45:10" -> "13/12/2026 20:45"
  static String mostrarConHoraVAMIQ(String iso) {
    if (iso.length < 16) return mostrarVAMIQ(iso);
    return '${mostrarVAMIQ(iso)} ${iso.substring(11, 16)}';
  }

  static DateTime parsearIsoVAMIQ(String iso) {
    final p = iso.substring(0, 10).split('-');
    return DateTime(int.parse(p[0]), int.parse(p[1]), int.parse(p[2]));
  }

  /// Días desde hoy hasta la fecha (negativo si ya venció).
  static int diasHastaVAMIQ(String iso, DateTime hoy) {
    // En UTC para que el cambio de hora (verano/invierno) no altere los días.
    final h = DateTime.utc(hoy.year, hoy.month, hoy.day);
    final f = parsearIsoVAMIQ(iso);
    return DateTime.utc(f.year, f.month, f.day).difference(h).inDays;
  }
}
