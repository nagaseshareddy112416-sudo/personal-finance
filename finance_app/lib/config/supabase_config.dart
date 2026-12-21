/// Supabase configuration for 24/7 mobile APK updates & storage.
class SupabaseConfig {
  static const String supabaseUrl = 'https://iycvijptlvzyvbdmvfmm.supabase.co';
  static const String supabaseAnonKey = 'sb_publishable_9EBNQe_03OMfuki3b67nHQ_9bL6WUlC';

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
}
