/// Preenchidos na compilação pelo GitHub Actions (secrets SUPABASE_URL e SUPABASE_ANON_KEY).
const _urlBruta = String.fromEnvironment('SUPABASE_URL');
const _chaveBruta = String.fromEnvironment('SUPABASE_ANON_KEY');

/// Limpa a URL: tira espaços, barras no final e caminhos como /rest/v1 ou /auth/v1.
String get supabaseUrl {
  var u = _urlBruta.trim();
  u = u.replaceAll(RegExp(r'/+$'), '');
  u = u.replaceAll(RegExp(r'/(rest|auth)/v1$'), '');
  u = u.replaceAll(RegExp(r'/+$'), '');
  return u;
}

String get supabaseAnonKey => _chaveBruta.trim();

bool get supabaseConfigurado => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
