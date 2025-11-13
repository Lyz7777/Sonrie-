import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static final SupabaseService _i = SupabaseService._();
  SupabaseService._();
  factory SupabaseService() => _i;

  Future<void> init() async {
    await Supabase.initialize(
      url: 'https://bjareogrffjtyhjiqcad.supabase.co',
      anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJqYXJlb2dyZmZqdHloamlxY2FkIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NjI5OTIzNDAsImV4cCI6MjA3ODU2ODM0MH0.Y-zZOMlwRa0_fNF3LamHLUkdmVcPpWY42hFYX-GRYMM',
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
  }

  SupabaseClient get client => Supabase.instance.client;
}