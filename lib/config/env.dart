/// Build-time configuration. Values come from
/// `--dart-define-from-file=env.json` (gitignored). Only the public
/// project URL and the publishable (anon) key may be passed here.
class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
