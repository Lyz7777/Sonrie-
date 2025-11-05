import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _i = SupabaseService._();
  SupabaseService._();
  factory SupabaseService() => _i;

  Future<void> init() async {
    await Supabase.initialize(
      url: 'https://mfyjytzfkkjhzgvfpdbb.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6Im1meWp5dHpma2tqaHpndmZwZGJiIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjAxMTYyNDYsImV4cCI6MjA3NTY5MjI0Nn0.3j9dmWmSHjZo_CwrFdfCGDv99HDs2t2jTuTko_BrPtw',
    );
  }

  SupabaseClient get client => Supabase.instance.client;
}