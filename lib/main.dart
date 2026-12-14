import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pantallas/cascaron.dart';
import 'util/estado_app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final prefs = await SharedPreferences.getInstance();
    final oscuro = prefs.getBool('modo_oscuro') ?? false;
    EstadoAppVAMIQ.temaVAMIQ.value = oscuro ? ThemeMode.dark : ThemeMode.light;
  } catch (_) {
    // Si no se puede leer la preferencia se usa el tema claro.
  }
  runApp(const AppNovaFarmaVAMIQ());
}

class AppNovaFarmaVAMIQ extends StatelessWidget {
  const AppNovaFarmaVAMIQ({super.key});

  static const Color rojoVAMIQ = Color(0xFFC62828);

  ThemeData _temaVAMIQ(Brightness brillo) => ThemeData(
        useMaterial3: true,
        colorScheme:
            ColorScheme.fromSeed(seedColor: rojoVAMIQ, brightness: brillo),
      );

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: EstadoAppVAMIQ.temaVAMIQ,
      builder: (context, modo, _) => MaterialApp(
        title: 'Botica NovaFarma',
        debugShowCheckedModeBanner: false,
        theme: _temaVAMIQ(Brightness.light),
        darkTheme: _temaVAMIQ(Brightness.dark),
        themeMode: modo,
        home: const CascaronVAMIQ(),
      ),
    );
  }
}
