import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:animate_do/animate_do.dart';
import 'dashboard_view.dart';
import 'recording_view.dart';
import 'upload_view.dart';
import 'history_view.dart';
import '../widgets/underwater_background.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({Key? key}) : super(key: key);

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const DashboardView(),
    const RecordingView(),
    const UploadView(),
    const HistoryView(),
  ];

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;

    return UnderwaterBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('DORZ Zebrafish Tracker'),
          backgroundColor: Colors.transparent,
          elevation: 0,
          actions: [
            IconButton(
              icon: const Icon(Icons.logout, color: Color(0xFF00E5FF)),
              onPressed: () async {
                await Supabase.instance.client.auth.signOut();
              },
            ),
          ],
        ),
        body: isDesktop
            ? Row(
                children: [
                  NavigationRail(
                    backgroundColor: Colors.transparent,
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: (int index) {
                      setState(() {
                        _selectedIndex = index;
                      });
                    },
                    selectedIconTheme: const IconThemeData(
                      color: Color(0xFF00E5FF),
                    ),
                    unselectedIconTheme: const IconThemeData(
                      color: Colors.white54,
                    ),
                    selectedLabelTextStyle: const TextStyle(
                      color: Color(0xFF00E5FF),
                    ),
                    unselectedLabelTextStyle: const TextStyle(
                      color: Colors.white54,
                    ),
                    destinations: const [
                      NavigationRailDestination(
                        icon: Icon(Icons.dashboard),
                        label: Text('Dashboard'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.videocam),
                        label: Text('Record'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.file_upload),
                        label: Text('Upload'),
                      ),
                      NavigationRailDestination(
                        icon: Icon(Icons.history),
                        label: Text('History'),
                      ),
                    ],
                  ),
                  const VerticalDivider(
                    thickness: 1,
                    width: 1,
                    color: Colors.white24,
                  ),
                  Expanded(
                    child: FadeIn(
                      key: ValueKey(_selectedIndex),
                      duration: const Duration(milliseconds: 300),
                      child: _pages[_selectedIndex],
                    ),
                  ),
                ],
              )
            : FadeIn(
                key: ValueKey(_selectedIndex),
                duration: const Duration(milliseconds: 300),
                child: _pages[_selectedIndex],
              ),
        bottomNavigationBar: isDesktop
            ? null
            : BottomNavigationBar(
                backgroundColor: Colors.transparent,
                elevation: 0,
                currentIndex: _selectedIndex,
                onTap: (int index) {
                  setState(() {
                    _selectedIndex = index;
                  });
                },
                type: BottomNavigationBarType.fixed,
                selectedItemColor: const Color(0xFF00E5FF),
                unselectedItemColor: Colors.white54,
                items: const [
                  BottomNavigationBarItem(
                    icon: Icon(Icons.dashboard),
                    label: 'Dashboard',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.videocam),
                    label: 'Record',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.file_upload),
                    label: 'Upload',
                  ),
                  BottomNavigationBarItem(
                    icon: Icon(Icons.history),
                    label: 'History',
                  ),
                ],
              ),
      ),
    );
  }
}
