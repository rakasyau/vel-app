/// Public client configuration only.
///
/// The Supabase publishable/anon key is designed to be shipped in clients; it is
/// protected by Row Level Security. No LLM key ever appears here: Groq and
/// Gemini are called from Supabase Edge Functions (PRD section 10).
abstract final class VelEnv {
  static const supabaseUrl = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://owhgdbeqvpezobkrkpzj.supabase.co',
  );

  static const supabaseKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_cH07UR3eI-oWG5glXGh5Xg_CHxlrSsJ',
  );

  /// Physical width of the printed LKPD marker, in metres (12 cm).
  static const markerWidthMeters = 0.12;

  static const maxMessages = 30;
  static const maxHints = 3;
}
