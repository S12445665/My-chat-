
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const green = Color(0xFF00C853);
const black = Color(0xFF080808);

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (url.isNotEmpty && key.isNotEmpty) {
    await Supabase.initialize(url: url, anonKey: key);
  }

  runApp(const MyChatApp());
}

class MyChatApp extends StatelessWidget {
  const MyChatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MY CHAT',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: black,
        colorScheme: const ColorScheme.dark(primary: green),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('MY CHAT'),
        backgroundColor: black,
      ),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        children: const [
          Feature(Icons.chat, 'Messages'),
          Feature(Icons.people, 'Add People'),
          Feature(Icons.video_library, 'Videos'),
          Feature(Icons.live_tv, 'Live'),
          Feature(Icons.card_giftcard, 'Gifts'),
          Feature(Icons.person, 'Profile'),
          Feature(Icons.groups, 'Groups'),
          Feature(Icons.call, 'Calls'),
        ],
      ),
    );
  }
}

class Feature extends StatelessWidget {
  final IconData icon;
  final String name;

  const Feature(this.icon, this.name, {super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: const Color(0xFF171717),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: green, size: 40),
          const SizedBox(height: 12),
          Text(name, style: const TextStyle(fontSize: 17)),
        ],
      ),
    );
  }
}
