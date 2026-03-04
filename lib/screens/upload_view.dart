import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/components.dart';
import '../service/backend_service.dart';
import 'package:path/path.dart' as p;

class UploadView extends StatefulWidget {
  const UploadView({Key? key}) : super(key: key);

  @override
  State<UploadView> createState() => _UploadViewState();
}

class _UploadViewState extends State<UploadView> {
  final _experimentNameController = TextEditingController();
  PlatformFile? _selectedFile;
  bool _isProcessing = false;

  Future<void> _pickFile() async {
    FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.video,
    );
    if (result != null) {
      setState(() => _selectedFile = result.files.first);
    }
  }

  Future<void> _submitData() async {
    if (_experimentNameController.text.trim().isEmpty ||
        _selectedFile == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter an experiment name and select a file.'),
        ),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final user = Supabase.instance.client.auth.currentUser;
      final userId = user?.id ?? 'guest_id';

      // 1. Save record to Supabase
      final response = await Supabase.instance.client
          .from('experiments')
          .insert({
            'user_id': userId,
            'experiment_name': _experimentNameController.text,
            'type': 'upload',
            'file_name': _selectedFile!.name,
            'file_size': _selectedFile!.size,
            'status': 'processing',
          })
          .select()
          .single();

      final experimentId = response['id'].toString();

      // 2. Upload to Supabase Storage only if file < 50MB
      final file = File(_selectedFile!.path!);
      final fileExt = p.extension(_selectedFile!.path!);
      final fileName = '$experimentId$fileExt';
      final storagePath = 'videos/$fileName';

      if (file.lengthSync() < 50 * 1024 * 1024) {
        await Supabase.instance.client.storage
            .from('videos')
            .upload(storagePath, file);
      } else {
        print(
          "Video is >= 50MB, skipping Supabase upload, sending directly to backend.",
        );
      }

      // 3. Pass to Python Backend
      await BackendService.processVideoInPython(
        filePath: _selectedFile!.path ?? '',
        experimentId: experimentId,
      );

      // 4. Update status to completed
      await Supabase.instance.client
          .from('experiments')
          .update({
            'status': 'completed',
            'file_name':
                fileName, // Update with the stored filename logic if needed
          })
          .eq('id', response['id']);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Upload and Analysis Completed!')),
        );
      }

      setState(() {
        _experimentNameController.clear();
        _selectedFile = null;
      });
    } catch (e) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error: $e')));
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GlassCard(
        width: 450,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Upload Video for Analysis',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _experimentNameController,
              decoration: InputDecoration(
                labelText: 'Experiment Name',
                filled: true,
                fillColor: Colors.white.withOpacity(0.1),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 24),

            if (_selectedFile != null) ...[
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.black26,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'File: ${_selectedFile!.name}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Size: ${(_selectedFile!.size / (1024 * 1024)).toStringAsFixed(2)} MB',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              // Optional: Change file button
              TextButton.icon(
                onPressed: _pickFile,
                icon: const Icon(Icons.refresh, color: Color(0xFF00E5FF)),
                label: const Text(
                  'Change File',
                  style: TextStyle(color: Color(0xFF00E5FF)),
                ),
              ),
              const SizedBox(height: 16),
            ] else ...[
              InkWell(
                onTap: _pickFile,
                child: Container(
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white38),
                  ),
                  child: const Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.cloud_upload,
                        size: 48,
                        color: Color(0xFF00E5FF),
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Click to browse video file',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            const SizedBox(height: 24),
            _isProcessing
                ? const Center(
                    child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
                  )
                : GlowButton(text: 'Analyze Video', onPressed: _submitData),
          ],
        ),
      ),
    );
  }
}
