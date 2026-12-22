/// Supabase project configuration.
///
/// Provide values either by passing `--dart-define` flags when running/building:
/// ```bash
/// flutter run \
///   --dart-define=SUPABASE_URL=https://your-project.supabase.co \
///   --dart-define=SUPABASE_ANON_KEY=your-anon-key
/// ```
/// or by pasting them directly into the `defaultValue` strings below for local
/// team testing.
class SupabaseConfig {
  static const String url = String.fromEnvironment(
    'SUPABASE_URL',
    defaultValue: 'https://wyoxuhwojhlscjfsuivm.supabase.co',
  );

  static const String anonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
    defaultValue: 'sb_publishable_Ddh5M_2pLYy2a0aTTn95lQ_M6DngM4p',
  );

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
