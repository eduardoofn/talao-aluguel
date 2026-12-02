import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../state/app_state.dart';
import 'moradores_tab.dart';
import 'recibo_tab.dart';
import 'theme.dart';

class HomePage extends StatefulWidget {
  final AppState state;
  const HomePage({super.key, required this.state});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with WidgetsBindingObserver {
  AppState get s => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => s.sincronizar());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState st) {
    if (st == AppLifecycleState.resumed) s.sincronizar();
  }

  IconData get _icone {
    switch (s.status) {
      case SyncStatus.sincronizando:
        return Icons.sync;
      case SyncStatus.ok:
        return s.pendentes > 0 ? Icons.cloud_upload_outlined : Icons.cloud_done_outlined;
      case SyncStatus.login:
      case SyncStatus.semPermissao:
        return Icons.lock_outline;
      case SyncStatus.nunca:
      case SyncStatus.offline:
      case SyncStatus.naoConfigurado:
        return Icons.cloud_off_outlined;
    }
  }

  Color get _corIcone {
    switch (s.status) {
      case SyncStatus.ok:
        return s.pendentes > 0 ? Cores.alerta : const Color(0xFF8BC79A);
      case SyncStatus.sincronizando:
        return Colors.white;
      default:
        return Cores.alerta;
    }
  }

  Future<void> _painelSync() async {
    await showModalBottomSheet(
      context: context,
      backgroundColor: Cores.graphite2,
      isScrollControlled: true,
      builder: (ctx) => _PainelSync(state: s),
    );
  }

  Future<void> _exportar() async {
    final todos = await s.local.todos();
    final json = const JsonEncoder.withIndent('  ').convert({
      'exportado_em': DateTime.now().toIso8601String(),
      'moradores': todos.map((m) => m.toJson()).toList(),
    });
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/talao-backup-${DateTime.now().millisecondsSinceEpoch}.json');
    await f.writeAsString(json);
    await Share.shareXFiles([XFile(f.path, mimeType: 'application/json')], subject: 'Backup do Talão de Aluguel');
  }

  Future<void> _novoUsuario() async {
    final ok = await showDialog<bool>(context: context, builder: (_) => _NovoUsuarioDialog(state: s));
    if (ok == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Usuário cadastrado. Já pode entrar com ele.')));
    }
  }

  Future<void> _sair() async {
    final pend = s.pendentes;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sair'),
        content: Text(pend > 0
            ? 'Há $pend alteração(ões) ainda não sincronizada(s). Se sair agora, elas serão perdidas.'
            : 'Os dados deste aparelho serão apagados e baixados de novo no próximo login.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sair')),
        ],
      ),
    );
    if (ok == true) await s.sair();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('TALÃO DE ALUGUEL'),
          actions: [
            ListenableBuilder(
              listenable: s,
              builder: (_, __) => IconButton(
                tooltip: s.textoStatus,
                onPressed: _painelSync,
                icon: Icon(_icone, color: _corIcone),
              ),
            ),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'sync') s.sincronizar();
                if (v == 'backup') _exportar();
                if (v == 'usuario') _novoUsuario();
                if (v == 'sair') _sair();
              },
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'sync', child: Text('Sincronizar agora')),
                PopupMenuItem(value: 'usuario', child: Text('Cadastrar usuário (login)')),
                PopupMenuItem(value: 'backup', child: Text('Exportar backup (JSON)')),
                PopupMenuItem(value: 'sair', child: Text('Sair')),
              ],
            ),
          ],
          bottom: const TabBar(
            indicatorColor: Cores.stamp,
            labelColor: Colors.white,
            unselectedLabelColor: Cores.muted,
            labelStyle: TextStyle(fontFamily: 'ArchivoNarrow', fontWeight: FontWeight.w600, letterSpacing: 1.8),
            tabs: [Tab(text: 'RECIBO'), Tab(text: 'MORADORES')],
          ),
        ),
        body: TabBarView(
          children: [
            ReciboTab(state: s),
            MoradoresTab(state: s),
          ],
        ),
      ),
    );
  }
}

class _PainelSync extends StatefulWidget {
  final AppState state;
  const _PainelSync({required this.state});

  @override
  State<_PainelSync> createState() => _PainelSyncState();
}

class _PainelSyncState extends State<_PainelSync> {
  final _senha = TextEditingController();
  String? _msg;
  bool _ocupado = false;

  String _quando(DateTime? d) {
    if (d == null) return 'nunca';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year} às ${two(d.hour)}:${two(d.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.state;
    return ListenableBuilder(
      listenable: s,
      builder: (context, _) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('SINCRONIZAÇÃO', style: rotuloStyle),
            const SizedBox(height: 10),
            Text(s.textoStatus, style: const TextStyle(fontSize: 16, color: Colors.white)),
            const SizedBox(height: 6),
            Text('Usuário: ${s.usuarioExibicao.isEmpty ? '—' : s.usuarioExibicao}', style: const TextStyle(color: Cores.muted)),
            Text('Última sincronização: ${_quando(s.ultimaSync)}', style: const TextStyle(color: Cores.muted)),
            if (s.status == SyncStatus.offline) ...[
              const SizedBox(height: 10),
              const Text(
                'Se a internet está ok, o banco gratuito do Supabase pode ter pausado por falta de uso. '
                'Entre no painel do Supabase e clique em "Resume project". Nada se perde: o que você fizer aqui fica guardado e sobe depois.',
                style: TextStyle(color: Cores.muted, fontSize: 13),
              ),
            ],
            if (s.status == SyncStatus.login) ...[
              const SizedBox(height: 14),
              TextField(
                controller: _senha,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Senha'),
              ),
            ],
            if (_msg != null) ...[
              const SizedBox(height: 8),
              Text(_msg!, style: const TextStyle(color: Cores.perigo)),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _ocupado || s.status == SyncStatus.sincronizando
                  ? null
                  : () async {
                      setState(() {
                        _ocupado = true;
                        _msg = null;
                      });
                      if (s.status == SyncStatus.login) {
                        final m = await s.reautenticar(_senha.text);
                        if (mounted) setState(() => _msg = m);
                      } else {
                        await s.sincronizar();
                      }
                      if (mounted) setState(() => _ocupado = false);
                    },
              icon: const Icon(Icons.sync),
              label: Text(s.status == SyncStatus.login ? 'Entrar e sincronizar' : 'Sincronizar agora'),
            ),
          ],
        ),
      ),
    );
  }
}

class _NovoUsuarioDialog extends StatefulWidget {
  final AppState state;
  const _NovoUsuarioDialog({required this.state});

  @override
  State<_NovoUsuarioDialog> createState() => _NovoUsuarioDialogState();
}

class _NovoUsuarioDialogState extends State<_NovoUsuarioDialog> {
  final _nome = TextEditingController();
  final _usuario = TextEditingController();
  final _senha = TextEditingController();
  bool _ver = false;
  bool _salvando = false;
  String? _erro;

  @override
  void dispose() {
    _nome.dispose();
    _usuario.dispose();
    _senha.dispose();
    super.dispose();
  }

  String get _loginPrevia {
    final u = _usuario.text.trim();
    return u.contains('@') ? u.toLowerCase() : AppState.normalizarUsuario(u);
  }

  Future<void> _salvar() async {
    setState(() {
      _salvando = true;
      _erro = null;
    });
    final msg = await widget.state.cadastrarUsuario(
      nome: _nome.text,
      usuario: _usuario.text,
      senha: _senha.text,
    );
    if (!mounted) return;
    if (msg == null) {
      Navigator.pop(context, true);
    } else {
      setState(() {
        _salvando = false;
        _erro = msg;
      });
    }
  }

  Widget _campo(String rotulo, Widget campo) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(rotulo.toUpperCase(), style: rotuloStyle),
            ),
            campo,
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Cadastrar usuário'),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _campo('Nome', TextField(controller: _nome, textCapitalization: TextCapitalization.words)),
              _campo(
                'Usuário (login)',
                TextField(
                  controller: _usuario,
                  autocorrect: false,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(hintText: 'ex.: maria'),
                ),
              ),
              if (_usuario.text.trim().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text('Vai entrar como: $_loginPrevia',
                      style: const TextStyle(color: Cores.muted, fontSize: 12.5)),
                ),
              _campo(
                'Senha (mín. 6 caracteres)',
                TextField(
                  controller: _senha,
                  obscureText: !_ver,
                  decoration: InputDecoration(
                    suffixIcon: IconButton(
                      icon: Icon(_ver ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _ver = !_ver),
                    ),
                  ),
                ),
              ),
              if (_erro != null) Text(_erro!, style: const TextStyle(color: Cores.perigo)),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancelar')),
        FilledButton(
          onPressed: _salvando ? null : _salvar,
          child: _salvando
              ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Cadastrar'),
        ),
      ],
    );
  }
}
