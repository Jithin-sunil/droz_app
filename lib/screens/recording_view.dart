import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path/path.dart' as p;
import '../main.dart';
import '../widgets/components.dart';
import '../service/backend_service.dart';

class RecordingView extends StatefulWidget {
  const RecordingView({Key? key}) : super(key: key);

  @override
  State<RecordingView> createState() => _RecordingViewState();
}

class _RecordingViewState extends State<RecordingView> {
  CameraController? _cameraController;
  Timer? _timer;
  int _remainingSeconds = 0;
  bool _isRecording = false;
  bool _isSetupComplete = false;

  final _experimentNameController = TextEditingController();
  final _durationController = TextEditingController();

  Future<void> _initCamera() async {
    if (cameras.isEmpty) return;
    _cameraController = CameraController(cameras[0], ResolutionPreset.high);
    await _cameraController!.initialize();
    if (!mounted) return;
    setState(() {});
  }

  void _startSetup() {
    if (_experimentNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter an Experiment Name')),
      );
      return;
    }

    int duration = int.tryParse(_durationController.text) ?? 0;
    _remainingSeconds = duration;

    setState(() {
      _isSetupComplete = true;
    });
    _initCamera();
  }

  Future<void> _startRecording() async {
    if (_cameraController == null || !_cameraController!.value.isInitialized)
      return;

    await _cameraController!.startVideoRecording();
    setState(() => _isRecording = true);

    if (_remainingSeconds > 0) {
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) async {
        if (_remainingSeconds > 0) {
          setState(() => _remainingSeconds--);
        } else {
          _timer?.cancel();
          await _stopRecording();
        }
      });
    }
  }

  Future<void> _stopRecording() async {
    if (_cameraController != null &&
        _cameraController!.value.isRecordingVideo) {
      final file = await _cameraController!.stopVideoRecording();

      setState(() {
        _isRecording = false;
        _isSetupComplete = false;
      });
      _timer?.cancel();

      try {
        final user = Supabase.instance.client.auth.currentUser;
        final userId = user?.id ?? 'guest_id';

        // 1. Save record to Supabase
        final response = await Supabase.instance.client
            .from('experiments')
            .insert({
              'user_id': userId,
              'experiment_name': _experimentNameController.text,
              'type': 'record',
              'file_name': file.name,
              'status': 'processing',
            })
            .select()
            .single();

        final experimentId = response['id'].toString();

        // 2. Upload to Supabase Storage if < 50MB
        final videoFile = File(file.path);
        final fileExt = p.extension(file.path);
        final fileName = '$experimentId$fileExt';
        final storagePath = 'videos/$fileName';

        if (videoFile.lengthSync() < 50 * 1024 * 1024) {
          await Supabase.instance.client.storage
              .from('videos')
              .upload(storagePath, videoFile);
        } else {
          print(
            "Recorded video is >= 50MB. Skipping database upload, sending to python backend.",
          );
        }

        // 3. Pass to Python Backend
        await BackendService.processVideoInPython(
          filePath: file.path,
          experimentId: experimentId,
        );

        // 4. Update status to completed
        await Supabase.instance.client
            .from('experiments')
            .update({'status': 'completed', 'file_name': fileName})
            .eq('id', experimentId);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Recording, Upload, and Analysis Completed!'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text('Error: $e')));
        }
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isSetupComplete) {
      return Center(
        child: GlassCard(
          width: 500,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Setup Recording',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _experimentNameController,
                decoration: InputDecoration(
                  labelText: 'Experiment Name (e.g., Trial 1)',
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _durationController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Timer Duration in Seconds (optional)',
                  filled: true,
                  fillColor: Colors.white.withOpacity(0.1),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              GlowButton(
                text: 'Proceed to Camera',
                onPressed: _startSetup,
                icon: Icons.camera_alt,
              ),
            ],
          ),
        ),
      );
    }

    String timerText = _remainingSeconds > 0
        ? '${(_remainingSeconds ~/ 60).toString().padLeft(2, '0')}:${(_remainingSeconds % 60).toString().padLeft(2, '0')}'
        : 'MANUAL';

    return Center(
      child: GlassCard(
        width: 600,
        height: 600,
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.fiber_manual_record,
                      color: _isRecording ? Colors.redAccent : Colors.grey,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _isRecording ? 'RECORDING LIVE' : 'STOPPED',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.redAccent,
                      ),
                    ),
                  ],
                ),
                Text(
                  timerText,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child:
                    _cameraController == null ||
                        !_cameraController!.value.isInitialized
                    ? const Center(child: CircularProgressIndicator())
                    : CameraPreview(_cameraController!),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (!_isRecording)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF00E5FF),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: _startRecording,
                    child: const Text('Start Recording'),
                  ),
                if (_isRecording)
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.redAccent,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _stopRecording,
                    child: const Text('Stop Recording'),
                  ),
                const SizedBox(width: 16),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _isSetupComplete = false;
                      _isRecording = false;
                    });
                    _timer?.cancel();
                    if (_cameraController != null &&
                        _cameraController!.value.isRecordingVideo) {
                      _cameraController!.stopVideoRecording();
                    }
                  },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
