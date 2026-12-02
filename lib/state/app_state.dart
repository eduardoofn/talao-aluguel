import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../config.dart';
import '../data/local_db.dart';
import '../models/morador.dart';
import '../util/formatos.dart';

enum SyncStatus { nunca, sincronizando, ok, offline, login, semPermissao, naoConfigurado }

class AppState extends ChangeNotifier {
  final LocalDb local = LocalDb();
  late SharedPreferences _prefs;

  List<Morador> moradores = [];
  SyncStatus status = SyncStatus.nunca;
  String? erroSync;
  DateTime? ultimaSync;
  int pendentes = 0;

  String? usuarioEmail;
  String recebedor = '';
  bool assinatura = true;

  bool _sincronizando = false;
  bool _deNovo = false;
  Timer? _timer;

  SupabaseClient? get _sb {
    if (!supabaseConfigurado) return null;
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null; // initialize falhou
    }
  }
  bool get logado => usuarioEmail != null;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    usuarioEmail = _prefs.getString('usuario_email');
    recebedor = _prefs.getString('recebedor') ?? '';
    assinatura = _prefs.getBool('assinatura') ?? true;
    final u = _prefs.getString('ultima_sync');
    ultimaSync = u == null ? null : DateTime.tryParse(u);
    if (!supabaseConfigurado) status = SyncStatus.naoConfigurado;
    await recarregar();
  }

  Future<void> recarregar() async {
    moradores = await local.todos();
    pendentes = await local.contarPendentes();
    notifyListeners();
  }

  // ---------------- preferências do aparelho ----------------
  Future<void> setRecebedor(String v) async {
    recebedor = v;
    await _prefs.setString('recebedor', v);
  }

  Future<void> setAssinatura(bool v) async {
    assinatura = v;
    await _prefs.setBool('assinatura', v);
    notifyListeners();
  }

  // ---------------- login ----------------
  Future<String?> entrar(String email, String senha) async {
    final sb = _sb;
    if (sb == null) return 'O app foi compilado sem os dados do Supabase (veja o README).';
    try {
      final emailReal = loginParaEmail(email);
      await sb.auth
          .signInWithPassword(email: emailReal, password: senha)
          .timeout(const Duration(seconds: 20));
      usuarioEmail = emailReal;
      await _prefs.setString('usuario_email', usuarioEmail!);
      notifyListeners();
      unawaited(sincronizar());
      return null;
    } on AuthException catch (e) {
      final code = e.statusCode ?? '';
      if (code.isEmpty || code.startsWith('5')) {
        return 'Sem conexão com o servidor. Verifique a internet (ou se o banco está pausado no Supabase).';
      }
      if (e.message.toLowerCase().contains('invalid login credentials')) {
        return 'Usuário ou senha incorretos.';
      }
      return 'Erro do servidor (${e.statusCode}): ${e.message}';
    } catch (_) {
      return 'Sem conexão com o servidor. Verifique a internet (ou se o banco está pausado no Supabase).';
    }
  }

  Future<void> sair() async {
    try {
      await _sb?.auth.signOut().timeout(const Duration(seconds: 8));
    } catch (_) {}
    usuarioEmail = null;
    await _prefs.remove('usuario_email');
    await _prefs.remove('ultima_sync');
    ultimaSync = null;
    await local.apagarTudo();
    status = supabaseConfigurado ? SyncStatus.nunca : SyncStatus.naoConfigurado;
    await recarregar();
  }


  // ---------------- usuários (login por nome) ----------------
  /// Logins sem "@" viram um e-mail interno: "maria" -> maria@usuarios.talao-aluguel.app
  static const dominioLogin = 'usuarios.talao-aluguel.app';

  static String normalizarUsuario(String s) => semAcento(s.trim().toLowerCase())
      .replaceAll(RegExp(r'\s+'), '.')
      .replaceAll(RegExp(r'[^a-z0-9._-]'), '');

  static String loginParaEmail(String login) {
    final t = login.trim().toLowerCase();
    if (t.contains('@')) return t;
    return '${normalizarUsuario(t)}@$dominioLogin';
  }

  /// O que mostrar na tela: o nome de usuário (ou o e-mail, para quem entra com e-mail).
  String get usuarioExibicao {
    final e = usuarioEmail ?? '';
    return e.endsWith('@$dominioLogin') ? e.substring(0, e.length - dominioLogin.length - 1) : e;
  }

  /// Cadastra um novo login sem derrubar a sessão de quem está logado.
  Future<String?> cadastrarUsuario({required String nome, required String usuario, required String senha}) async {
    final sb = _sb;
    if (sb == null) return 'App sem configuração do Supabase.';
    if (sb.auth.currentSession == null) return 'Sua sessão expirou. Entre de novo e tente outra vez.';
    final login = usuario.contains('@') ? usuario.trim().toLowerCase() : normalizarUsuario(usuario);
    if (login.isEmpty) return 'Informe o usuário.';
    if (senha.length < 6) return 'A senha precisa ter pelo menos 6 caracteres.';
    final email = loginParaEmail(login);
    const t = Duration(seconds: 20);

    // 1) libera o login na tabela de membros (só membros conseguem fazer isso)
    try {
      await sb
          .from('membros')
          .upsert({'email': email, 'nome': nome.trim()}, onConflict: 'email', ignoreDuplicates: true)
          .timeout(t);
    } on PostgrestException catch (e) {
      return 'Sem permissão para cadastrar usuários (${e.message}). Rode o SQL de atualização no Supabase.';
    } catch (_) {
      return 'Sem conexão com o servidor.';
    }

    // 2) cria o login num cliente separado (não mexe na sessão atual)
    final tmp = GoTrueClient(
      url: '$supabaseUrl/auth/v1',
      headers: {'apikey': supabaseAnonKey},
      autoRefreshToken: false,
      flowType: AuthFlowType.implicit,
    );
    try {
      await tmp.signUp(email: email, password: senha, data: {'nome': nome.trim()}).timeout(t);
      return null;
    } on AuthException catch (e) {
      final m = e.message.toLowerCase();
      if (m.contains('already') || m.contains('registered') || m.contains('exists')) {
        return 'Esse usuário já existe.';
      }
      if (m.contains('signup') && (m.contains('disabled') || m.contains('not allowed'))) {
        return 'No Supabase, ligue "Allow new users to sign up" (Authentication > Sign In / Providers).';
      }
      return 'Erro do servidor (${e.statusCode}): ${e.message}';
    } catch (_) {
      return 'Sem conexão com o servidor.';
    } finally {
      tmp.dispose();
    }
  }

  // ---------------- edição local ----------------
  Future<void> salvarMorador({
    String? id,
    required String nome,
    required String cpf,
    required int venc,
    required double valor,
    required String endereco,
    required String cidade,
  }) async {
    final agora = DateTime.now().toUtc();
    final m = Morador(
      id: id ?? const Uuid().v4(),
      nome: nome,
      cpf: cpf,
      venc: venc,
      valor: valor,
      endereco: endereco,
      cidade: cidade,
      updatedAt: agora,
      dirty: true,
    );
    await local.gravar(m);
    await recarregar();
    _agendarSync();
  }

  Future<void> excluirMorador(String id) async {
    final m = await local.porId(id);
    if (m == null) return;
    m
      ..deleted = true
      ..dirty = true
      ..updatedAt = DateTime.now().toUtc();
    await local.gravar(m);
    await recarregar();
    _agendarSync();
  }

  void _agendarSync() {
    _timer?.cancel();
    _timer = Timer(const Duration(seconds: 2), () => sincronizar());
  }

  // ---------------- sincronização ----------------
  /// Puxa tudo do Supabase, resolve conflitos (vence a edição mais recente) e envia o que está pendente.
  Future<void> sincronizar() async {
    final sb = _sb;
    if (sb == null) {
      status = SyncStatus.naoConfigurado;
      notifyListeners();
      return;
    }
    if (!logado) return;
    if (_sincronizando) {
      _deNovo = true;
      return;
    }
    _sincronizando = true;
    status = SyncStatus.sincronizando;
    erroSync = null;
    notifyListeners();

    const t = Duration(seconds: 20);
    try {
      if (sb.auth.currentSession == null) {
        status = SyncStatus.login;
        return;
      }
      if (sb.auth.currentSession!.isExpired) {
        await sb.auth.refreshSession().timeout(t);
      }

      // 1) PULL
      final remotos = await sb.from('moradores').select().timeout(t);
      final locais = {for (final m in await local.todos(incluirExcluidos: true)) m.id: m};
      for (final r in remotos) {
        final rm = Morador.fromRemote(Map<String, dynamic>.from(r));
        final lm = locais[rm.id];
        if (lm != null && lm.dirty && lm.updatedAt.isAfter(rm.updatedAt)) continue; // local mais novo: será enviado
        await local.gravar(rm);
      }

      // 2) PUSH
      final pend = await local.pendentes();
      if (pend.isNotEmpty) {
        await sb.from('moradores').upsert(pend.map((m) => m.toRemote()).toList()).timeout(t);
        for (final m in pend) {
          await local.marcarLimpo(m.id, m.updatedAt);
        }
      }

      ultimaSync = DateTime.now();
      await _prefs.setString('ultima_sync', ultimaSync!.toIso8601String());
      status = SyncStatus.ok;
    } on AuthException catch (e) {
      final code = e.statusCode ?? '';
      if (code.isEmpty || code.startsWith('5')) {
        status = SyncStatus.offline;
      } else {
        status = SyncStatus.login;
      }
      erroSync = e.message;
    } on PostgrestException catch (e) {
      final c = e.code ?? '';
      if (c == '42501') {
        status = SyncStatus.semPermissao;
      } else if (c.startsWith('PGRST3') || e.message.toLowerCase().contains('jwt')) {
        status = SyncStatus.login;
      } else {
        status = SyncStatus.offline;
      }
      erroSync = e.message;
    } catch (e) {
      status = SyncStatus.offline;
      erroSync = e.toString();
    } finally {
      _sincronizando = false;
      await recarregar();
      if (_deNovo) {
        _deNovo = false;
        unawaited(sincronizar());
      }
    }
  }

  /// Entra de novo (sessão expirada) sem apagar os dados locais.
  Future<String?> reautenticar(String senha) async {
    if (usuarioEmail == null) return 'Sem usuário.';
    final msg = await entrar(usuarioEmail!, senha);
    return msg;
  }

  String get textoStatus {
    switch (status) {
      case SyncStatus.nunca:
        return 'Ainda não sincronizado';
      case SyncStatus.sincronizando:
        return 'Sincronizando…';
      case SyncStatus.ok:
        return pendentes > 0 ? '$pendentes alteração(ões) pendente(s)' : 'Sincronizado';
      case SyncStatus.offline:
        return 'Sem conexão (ou banco pausado) — alterações ficam guardadas aqui';
      case SyncStatus.login:
        return 'Sessão expirada — entre de novo para sincronizar';
      case SyncStatus.semPermissao:
        return 'Seu e-mail não está liberado na tabela de membros';
      case SyncStatus.naoConfigurado:
        return 'App sem configuração do Supabase';
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
