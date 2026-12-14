/// FEFO: primero se vende el lote que vence antes (igual que el escritorio).
class LoteStockVAMIQ {
  final int loteId;
  final String vencimiento; // ISO yyyy-MM-dd
  final int cantidad;
  const LoteStockVAMIQ(this.loteId, this.vencimiento, this.cantidad);
}

class AsignacionVAMIQ {
  final int loteId;
  final int cantidad;
  const AsignacionVAMIQ(this.loteId, this.cantidad);
}

class FefoVAMIQ {
  /// Reparte [pedido] unidades entre los lotes. Devuelve null si no alcanza.
  static List<AsignacionVAMIQ>? repartirVAMIQ(
      List<LoteStockVAMIQ> lotes, int pedido) {
    if (pedido <= 0) return <AsignacionVAMIQ>[];
    final orden = lotes.where((l) => l.cantidad > 0).toList()
      ..sort((a, b) {
        final c = a.vencimiento.compareTo(b.vencimiento);
        return c != 0 ? c : a.loteId.compareTo(b.loteId);
      });
    var falta = pedido;
    final res = <AsignacionVAMIQ>[];
    for (final l in orden) {
      if (falta == 0) break;
      final toma = l.cantidad < falta ? l.cantidad : falta;
      res.add(AsignacionVAMIQ(l.loteId, toma));
      falta -= toma;
    }
    return falta == 0 ? res : null;
  }
}
