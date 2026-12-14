// Pruebas de la lógica pura (dinero, fechas y FEFO). Se ejecutan con: flutter test
import 'package:flutter_test/flutter_test.dart';
import 'package:novafarma_movil/logica/fefo.dart';
import 'package:novafarma_movil/util/dinero.dart';
import 'package:novafarma_movil/util/fecha.dart';

void main() {
  group('Dinero', () {
    test('formatea céntimos', () {
      expect(DineroVAMIQ.formatearVAMIQ(1250), 'S/ 12.50');
      expect(DineroVAMIQ.formatearVAMIQ(5), 'S/ 0.05');
      expect(DineroVAMIQ.formatearVAMIQ(123456), 'S/ 1,234.56');
      expect(DineroVAMIQ.formatearVAMIQ(-300), '-S/ 3.00');
    });

    test('lee texto a céntimos', () {
      expect(DineroVAMIQ.parsearVAMIQ('12.5'), 1250);
      expect(DineroVAMIQ.parsearVAMIQ('12,50'), 1250);
      expect(DineroVAMIQ.parsearVAMIQ('7'), 700);
      expect(DineroVAMIQ.parsearVAMIQ('abc'), isNull);
      expect(DineroVAMIQ.parsearVAMIQ('1.234'), isNull);
      expect(DineroVAMIQ.parsearVAMIQ(''), isNull);
    });

    test('separa IGV 18 % de un total con IGV', () {
      expect(DineroVAMIQ.baseSinIgvVAMIQ(11800), 10000);
      expect(DineroVAMIQ.igvDeVAMIQ(11800), 1800);
      final total = 1500;
      expect(
          DineroVAMIQ.baseSinIgvVAMIQ(total) + DineroVAMIQ.igvDeVAMIQ(total),
          total);
    });
  });

  group('Fechas', () {
    test('formato y días', () {
      expect(FechaVAMIQ.aIsoVAMIQ(DateTime(2026, 3, 5)), '2026-03-05');
      expect(FechaVAMIQ.mostrarVAMIQ('2026-03-05'), '05/03/2026');
      expect(FechaVAMIQ.mostrarConHoraVAMIQ('2026-03-05T08:09:10'),
          '05/03/2026 08:09');
      final hoy = DateTime(2026, 3, 5, 15, 30);
      expect(FechaVAMIQ.diasHastaVAMIQ('2026-03-15', hoy), 10);
      expect(FechaVAMIQ.diasHastaVAMIQ('2026-03-04', hoy), -1);
    });
  });

  group('FEFO', () {
    const lotes = [
      LoteStockVAMIQ(1, '2027-06-01', 10),
      LoteStockVAMIQ(2, '2026-12-01', 4),
      LoteStockVAMIQ(3, '2027-01-01', 0),
    ];

    test('toma primero el lote que vence antes', () {
      final r = FefoVAMIQ.repartirVAMIQ(lotes, 6)!;
      expect(r.length, 2);
      expect(r[0].loteId, 2);
      expect(r[0].cantidad, 4);
      expect(r[1].loteId, 1);
      expect(r[1].cantidad, 2);
    });

    test('devuelve null si no alcanza el stock', () {
      expect(FefoVAMIQ.repartirVAMIQ(lotes, 15), isNull);
    });

    test('pedido exacto y pedido cero', () {
      expect(FefoVAMIQ.repartirVAMIQ(lotes, 14)!.length, 2);
      expect(FefoVAMIQ.repartirVAMIQ(lotes, 0), isEmpty);
    });
  });
}
