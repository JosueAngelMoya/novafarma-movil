# Botica NovaFarma Móvil

App Android (Flutter) para consultar el inventario y vender desde el celular. Funciona **sin internet**: los datos viven en el propio celular (SQLite con `sqflite`). No tiene inicio de sesión ni roles.

## Qué hace
- **Inicio:** ventas de hoy, productos activos, alertas de stock bajo, lotes por vencer (30 días) y vencidos.
- **Productos:** buscar, crear, editar y quitar; ver lotes y vencimientos; ingresar lotes; ajustar cantidad por conteo.
- **Vender:** carrito, subtotal e IGV 18 %, descuento de stock por FEFO (vence primero, sale primero). Los lotes vencidos no se venden.
- **Historial:** ventas con su detalle.
- Modo noche (se recuerda con `shared_preferences`).
- Dinero en céntimos, igual que el sistema de escritorio. Los comprobantes no se emiten: es solo control interno.

## Ejecutar
```powershell
flutter create . --platforms=android --org pe.novafarma --project-name novafarma_movil
git checkout -- lib test pubspec.yaml     # por si create tocó algo
flutter pub get
flutter run                                # con el celular conectado por USB
```
APK: `flutter build apk --release` → `build\app\outputs\flutter-apk\app-release.apk`

Sin instalar nada: sube el repo a GitHub; el workflow `.github/workflows/apk.yml` compila el APK y lo deja en *Actions → Compilar APK → Artifacts*.

## Estructura (`lib/`)
| Archivo | Para qué sirve |
|---|---|
| `main.dart` | Arranque, tema rojo Material 3, modo noche |
| `datos/base_datos.dart` | Crea las tablas SQLite |
| `datos/repositorio.dart` | Todas las consultas: productos, lotes, ventas, kardex, resumen |
| `logica/fefo.dart` | Reparto FEFO (código puro, con pruebas) |
| `modelos/modelos.dart` | Clases de datos |
| `util/dinero.dart`, `util/fecha.dart` | Céntimos, IGV y fechas |
| `util/estado_app.dart` | Tema y aviso de "los datos cambiaron" |
| `pantallas/*.dart` | Cascarón con barra inferior, Inicio, Productos (+ formulario y detalle), Vender, Historial |

Pruebas: `flutter test` (dinero, fechas y FEFO).
