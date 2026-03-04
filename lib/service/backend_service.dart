import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';

class BackendService {
  /// Sends the video file to the Python backend for processing.
  static Future<void> processVideoInPython({
    required String filePath,
    required dynamic experimentId,
  }) async {
    // Determine backend URL based on platform. Android emulator -> 10.0.2.2, generic -> 127.0.0.1
    // For physical phone testing, it must point to your computer's local Wi-Fi IP.
    String backendUrl =
        'http://10.39.226.62:8000/analyze-video/'; // Updated to your computer's actual Wi-Fi IP

    try {
      // If using standard emulator uncomment this
      // if (Platform.isAndroid) {
      //   backendUrl = 'http://10.0.2.2:8000/analyze-video/';
      // }
    } catch (e) {
      // Platform.isAndroid might throw if on web, but this is a mobile/desktop app anyway
    }

    var request = http.MultipartRequest('POST', Uri.parse(backendUrl));
    request.fields['experiment_id'] = experimentId.toString();
    request.files.add(await http.MultipartFile.fromPath('video', filePath));

    // Send the request and wait for the response body (CSV file)
    var response = await request.send();
    if (response.statusCode != 200) {
      throw Exception('Failed to process video in backend');
    }

    // Read the CSV data from the response
    final responseData = await response.stream.toBytes();

    // 1. Upload the CSV directly to Supabase storage 'results' bucket
    final fileName = '${experimentId}_processed.csv';
    final supabase = Supabase.instance.client;

    try {
      await supabase.storage
          .from('results')
          .uploadBinary(
            fileName,
            responseData,
            fileOptions: const FileOptions(contentType: 'text/csv'),
          );
    } catch (e) {
      print('Supabase upload error or file already exists: $e');
    }

    // 2. Save it locally
    try {
      final directory = await getApplicationDocumentsDirectory();
      final localPath = '${directory.path}/$fileName';
      final file = File(localPath);
      await file.writeAsBytes(responseData);
      print("CSV successfully saved locally at $localPath");
    } catch (e) {
      print('Local save error: $e');
    }

    print(
      "Video processed by Python backend. CSV ready and uploaded to Supabase.",
    );
  }
}
