import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'config.dart';
import 'state/app_state.dart';
import 'ui/home_page.dart';
import 'ui/login_page.dart';
import 'ui/theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (supabaseConfigurado) {
    try {
      await Supabase.initialize(url: supabaseUrl, anonKey: supabaseAnonKey);
    } catch (_) {
      // Sem internet na abertura: o app segue offline normalmente.
    }
  }
  final state = AppState();
  await state.init();
  runApp(TalaoApp(state: state));
}

class TalaoApp extends StatelessWidget {
  final AppState state;
  const TalaoApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Talão de Aluguel',
      debugShowCheckedModeBanner: false,
      theme: temaTalao(),
      locale: const Locale('pt', 'BR'),
      supportedLocales: const [Locale('pt', 'BR')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: ListenableBuilder(
        listenable: state,
        builder: (context, _) => state.logado ? HomePage(state: state) : LoginPage(state: state),
      ),
    );
  }
}
