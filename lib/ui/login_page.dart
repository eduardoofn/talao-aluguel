import 'package:flutter/material.dart';

import '../config.dart';
import '../state/app_state.dart';
import 'theme.dart';

class LoginPage extends StatefulWidget {
  final AppState state;
  const LoginPage({super.key, required this.state});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _senha = TextEditingController();
  bool _carregando = false;
  bool _ver = false;
  String? _erro;

  Future<void> _entrar() async {
    if (_email.text.trim().isEmpty || _senha.text.isEmpty) {
      setState(() => _erro = 'Informe usuário e senha.');
      return;
    }
    setState(() {
      _carregando = true;
      _erro = null;
    });
    final msg = await widget.state.entrar(_email.text, _senha.text);
    if (!mounted) return;
    setState(() {
      _carregando = false;
      _erro = msg;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'TALÃO DE ALUGUEL',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'ArchivoNarrow',
                      fontWeight: FontWeight.w700,
                      fontSize: 26,
                      letterSpacing: 4,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'recibos e moradores · funciona offline',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Cores.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 32),
                  if (!supabaseConfigurado)
                    const _Aviso('Este APK foi gerado sem SUPABASE_URL / SUPABASE_ANON_KEY. '
                        'Cadastre os secrets no GitHub e gere de novo.'),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.text,
                    autocorrect: false,
                    autofillHints: const [AutofillHints.username],
                    decoration: const InputDecoration(labelText: 'Usuário (ou e-mail)'),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _senha,
                    obscureText: !_ver,
                    onSubmitted: (_) => _entrar(),
                    decoration: InputDecoration(
                      labelText: 'Senha',
                      suffixIcon: IconButton(
                        icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
                        onPressed: () => setState(() => _ver = !_ver),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_erro != null) _Aviso(_erro!),
                  FilledButton(
                    onPressed: _carregando ? null : _entrar,
                    style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                    child: _carregando
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Text('ENTRAR', style: TextStyle(letterSpacing: 2, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Precisa de internet só no primeiro acesso. Depois o app funciona offline e sincroniza quando der.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Cores.muted, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  final String texto;
  const _Aviso(this.texto);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF3A2A2A),
          border: Border.all(color: const Color(0xFF6A4340)),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(texto, style: const TextStyle(color: Color(0xFFF0C9C5), fontSize: 13)),
      );
}
