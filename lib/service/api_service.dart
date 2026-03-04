import 'package:supabase_flutter/supabase_flutter.dart';
// import 'package:http/http.dart' as http;

class ApiService {
  static final _supabase = Supabase.instance.client;

  static Future<String> createExperiment({
    required String name,
    required String type,
    required int durationMinutes,
    String? fileName,
    int? fileSize,
  }) async {
    final userId = _supabase.auth.currentUser!.id;
    final response = await _supabase.from('experiments').insert({
      'user_id': userId,
      'experiment_name': name,
      'session_type': type,
      'file_name': fileName ?? 'live_record_$name.mp4',
      'file_size': fileSize ?? 0,
      'duration_minutes': durationMinutes,
      'status': 'processing'
    }).select().single();
    
    return response['id'].toString();
  }

  static Future<void> processWithPythonBackend(String experimentId, String filePath) async {
    // TODO: Connect to your Python API here later
    /*
    var request = http.MultipartRequest('POST', Uri.parse('http://your-python-backend.com/api/analyze/'));
    request.fields['experiment_id'] = experimentId;
    request.files.add(await http.MultipartFile.fromPath('video', filePath));
    var response = await request.send();
    if (response.statusCode == 200) {
      await _supabase.from('experiments').update({'status': 'completed'}).eq('id', experimentId);
    }
    */
    
    // Simulating the backend delay for now
    await Future.delayed(const Duration(seconds: 3));
    await _supabase.from('experiments').update({'status': 'completed'}).eq('id', experimentId);
  }
}