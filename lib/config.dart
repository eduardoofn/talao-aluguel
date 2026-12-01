/// Preenchidos na compilação pelo GitHub Actions (secrets SUPABASE_URL e SUPABASE_ANON_KEY).
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

bool get supabaseConfigurado => supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
