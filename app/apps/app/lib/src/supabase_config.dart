/// Supabase project settings for ride rooms.
///
/// The publishable key is a client key meant to ship inside the app; row-level
/// security on the database is what protects rider data. Override at build time
/// with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_PUBLISHABLE_KEY=...`.
const String kSupabaseUrl = String.fromEnvironment(
  'SUPABASE_URL',
  defaultValue: 'https://betpumzjbamxtzcavvlu.supabase.co',
);

const String kSupabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
  defaultValue: 'sb_publishable_NP488A6MO2Ou6xk2BzBrkw_i-CX_qzZ',
);
