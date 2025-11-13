import 'dart:io';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../screens/services/supabase_service.dart';

class StorageService {
  static final StorageService _instance = StorageService._();
  StorageService._();
  factory StorageService() => _instance;

  final _supabase = SupabaseService().client;

  Future<String> uploadDiagnosisPhoto({
    required String userId,
    required String filePath,
  }) async {
    final file = File(filePath);
    final bytes = await file.readAsBytes();

    final fileName = '${userId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final path = 'diagnosis_photos/$fileName';

    await _supabase.storage.from('facial-analysis').uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            contentType: 'image/jpeg',
            upsert: false,
          ),
        );

    final publicUrl =
        _supabase.storage.from('facial-analysis').getPublicUrl(path);

    return publicUrl;
  }

  Future<void> deletePhoto(String photoUrl) async {
    try {
      final uri = Uri.parse(photoUrl);
      final pathSegments = uri.pathSegments;
      final fileName = pathSegments.last;

      await _supabase.storage
          .from('facial-analysis')
          .remove(['diagnosis_photos/$fileName']);
    } catch (e) {
      print('Error al eliminar foto: $e');
    }
  }
}

