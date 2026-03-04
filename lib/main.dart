import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:camera/camera.dart';
import 'screens/auth_screen.dart';
import 'screens/main_screen.dart';

List<CameraDescription> cameras = [];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Cameras
  try {
    cameras = await availableCameras();
  } on CameraException catch (e) {
    debugPrint('Camera error: ${e.description}');
  }

  // Initialize Supabase
  // REPLACE THESE WITH YOUR ACTUAL SUPABASE URL AND ANON KEY
  await Supabase.initialize(
    url: 'https://fxcrnhmhskoojlaaipbg.supabase.co',
    anonKey: 'sb_publishable_XSw_ZwOXtqZmo2QHj4-i-Q_iT_5YKkK',
  );

  runApp(const DorzApp());
}

class DorzApp extends StatelessWidget {
  const DorzApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DORZ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF071A21),
        fontFamily: 'Segoe UI',
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF00E5FF),
          secondary: Color(0xFF00E5FF),
        ),
      ),
      home: StreamBuilder<AuthState>(
        stream: Supabase.instance.client.auth.onAuthStateChange,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
              ),
            );
          }
          final session = snapshot.data?.session;
          return session != null ? const MainScreen() : const AuthScreen();
        },
      ),
    );
  }
}
