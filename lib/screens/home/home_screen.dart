import 'package:flutter/material.dart';
import '../upload/upload_screen.dart';
import '../settings/settings_screen.dart';
import 'photos_tab.dart';
import 'videos_tab.dart';
import 'docs_tab.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  // const keeps State alive across tab switches (no stream restarts)
  static const _tabs = <Widget>[
    PhotosTab(),
    VideosTab(),
    DocsTab(),
  ];

  static const _tabLabels = ['Photos', 'Videos', 'Docs'];
  static const _tabIcons = [
    Icons.photo_library_outlined,
    Icons.video_library_outlined,
    Icons.description_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tabLabels[_currentIndex]),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      body: _tabs[_currentIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        destinations: List.generate(
          3,
          (i) => NavigationDestination(
            icon: Icon(_tabIcons[i]),
            label: _tabLabels[i],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const UploadScreen()),
        ),
        child: const Icon(Icons.add),
      ),
    );
  }
}
