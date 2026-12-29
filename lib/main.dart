
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const green = Color(0xFF00C853);
const black = Color(0xFF080808);
const panel = Color(0xFF171717);

final db = Supabase.instance.client;

String get myId => db.auth.currentUser!.id;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  const url = String.fromEnvironment('SUPABASE_URL');
  const key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  if (url.isEmpty || key.isEmpty) {
    runApp(const ConfigErrorApp());
    return;
  }

  await Supabase.initialize(
    url: url,
    anonKey: key,
  );

  runApp(const MyChatApp());
}

class ConfigErrorApp extends StatelessWidget {
  const ConfigErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: Scaffold(
        backgroundColor: black,
        body: Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'MY CHAT configuration is missing. Check GitHub Secrets.',
              style: TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      ),
    );
  }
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
        colorScheme: const ColorScheme.dark(
          primary: green,
          surface: panel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: black,
          foregroundColor: Colors.white,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: db.auth.onAuthStateChange,
      builder: (context, snapshot) {
        if (db.auth.currentUser != null) {
          return const HomePage();
        }
        return const LoginPage();
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool signup = false;
  bool loading = false;

  Future<void> submit() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      message('Enter email and password');
      return;
    }

    setState(() => loading = true);

    try {
      if (signup) {
        await db.auth.signUp(
          email: email.text.trim(),
          password: password.text,
        );
        message('Account created. Check your email if verification is required.');
      } else {
        await db.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } on AuthException catch (e) {
      message(e.message);
    } catch (e) {
      message('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Image.asset(
                'assets/logo/my_chat_logo.png',
                height: 100,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.chat,
                  color: green,
                  size: 80,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'MY CHAT',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: green,
                ),
              ),
              const SizedBox(height: 28),
              TextField(
                controller: email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.email),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: password,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Password',
                  prefixIcon: Icon(Icons.lock),
                ),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: loading ? null : submit,
                  child: Text(
                    loading
                        ? 'Please wait...'
                        : signup
                            ? 'CREATE ACCOUNT'
                            : 'LOGIN',
                  ),
                ),
              ),
              TextButton(
                onPressed: () => setState(() => signup = !signup),
                child: Text(
                  signup
                      ? 'Already have an account? Login'
                      : 'Create a new account',
                  style: const TextStyle(color: green),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int selected = 0;

  final pages = const [
    AddPeoplePage(),
    MessagesPage(),
    VideosPage(),
    ProfilePage(),
  ];

  final titles = const [
    'Add People',
    'Messages',
    'Videos',
    'My Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'MY CHAT • ${titles[selected]}',
          style: const TextStyle(color: green),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await db.auth.signOut();
            },
          ),
        ],
      ),
      body: pages[selected],
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel,
        indicatorColor: green.withValues(alpha: 0.2),
        selectedIndex: selected,
        onDestinationSelected: (value) {
          setState(() => selected = value);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.person_add),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.play_circle),
            label: 'Videos',
          ),
          NavigationDestination(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class AddPeoplePage extends StatefulWidget {
  const AddPeoplePage({super.key});

  @override
  State<AddPeoplePage> createState() => _AddPeoplePageState();
}

class _AddPeoplePageState extends State<AddPeoplePage> {
  final search = TextEditingController();
  List<Map<String, dynamic>> users = [];
  bool loading = false;

  Future<void> findUsers() async {
    if (search.text.trim().isEmpty) return;

    setState(() => loading = true);

    try {
      final result = await db
          .from('profiles')
          .select('id, username, full_name, avatar_url')
          .ilike('username', '%${search.text.trim()}%')
          .neq('id', myId)
          .limit(30);

      if (mounted) {
        setState(() {
          users = List<Map<String, dynamic>>.from(result);
        });
      }
    } catch (e) {
      showMessage('Search failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> sendRequest(String receiver) async {
    try {
      await db.from('friend_requests').insert({
        'sender_id': myId,
        'receiver_id': receiver,
        'status': 'pending',
      });
      showMessage('Friend request sent');
    } catch (e) {
      showMessage('Could not send request: $e');
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            controller: search,
            onSubmitted: (_) => findUsers(),
            decoration: InputDecoration(
              hintText: 'Search username',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(Icons.search, color: green),
                onPressed: findUsers,
              ),
            ),
          ),
        ),
        if (loading)
          const CircularProgressIndicator(color: green),
        Expanded(
          child: ListView.builder(
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              return ListTile(
                leading: const CircleAvatar(
                  backgroundColor: panel,
                  child: Icon(Icons.person, color: green),
                ),
                title: Text(user['username']?.toString() ?? 'User'),
                subtitle: Text(user['full_name']?.toString() ?? ''),
                trailing: IconButton(
                  icon: const Icon(Icons.person_add, color: green),
                  onPressed: () => sendRequest(user['id'].toString()),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  Future<List<Map<String, dynamic>>> loadUsers() async {
    final result = await db
        .from('profiles')
        .select('id, username, full_name')
        .neq('id', myId)
        .order('username')
        .limit(100);

    return List<Map<String, dynamic>>.from(result);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: loadUsers(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: green),
          );
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final users = snapshot.data ?? [];

        if (users.isEmpty) {
          return const Center(child: Text('No users found yet'));
        }

        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, index) {
            final user = users[index];
            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: panel,
                child: Icon(Icons.person, color: green),
              ),
              title: Text(user['username']?.toString() ?? 'User'),
              subtitle: Text(user['full_name']?.toString() ?? ''),
              trailing: const Icon(Icons.arrow_forward_ios, size: 16),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatPage(
                      receiverId: user['id'].toString(),
                      receiverName:
                          user['username']?.toString() ?? 'User',
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class ChatPage extends StatefulWidget {
  final String receiverId;
  final String receiverName;

  const ChatPage({
    super.key,
    required this.receiverId,
    required this.receiverName,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final textController = TextEditingController();

  Future<List<Map<String, dynamic>>> loadMessages() async {
    final result = await db
        .from('messages')
        .select()
        .or(
          'and(sender_id.eq.$myId,receiver_id.eq.${widget.receiverId}),'
          'and(sender_id.eq.${widget.receiverId},receiver_id.eq.$myId)',
        )
        .order('created_at');

    return List<Map<String, dynamic>>.from(result);
  }

  Future<void> sendMessage() async {
    final text = textController.text.trim();
    if (text.isEmpty) return;

    try {
      await db.from('messages').insert({
        'sender_id': myId,
        'receiver_id': widget.receiverId,
        'content': text,
      });

      textController.clear();
      if (mounted) setState(() {});
    } catch (e) {
      showMessage('Message failed: $e');
    }
  }

  void showMessage(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  @override
  void dispose() {
    textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.receiverName)),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<Map<String, dynamic>>>(
              future: loadMessages(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(color: green),
                  );
                }

                if (snapshot.hasError) {
                  return Center(child: Text('${snapshot.error}'));
                }

                final messages = snapshot.data ?? [];

                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final item = messages[index];
                    final mine = item['sender_id'] == myId;

                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine ? green : panel,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          item['content']?.toString() ?? '',
                          style: TextStyle(
                            color: mine ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: textController,
                    decoration: const InputDecoration(
                      hintText: 'Write a message...',
                    ),
                  ),
                ),
                IconButton(
                  onPressed: sendMessage,
                  icon: const Icon(Icons.send, color: green),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class VideosPage extends StatefulWidget {
  const VideosPage({super.key});

  @override
  State<VideosPage> createState() => _VideosPageState();
}

class _VideosPageState extends State<VideosPage> {
  bool uploading = false;

  Future<void> uploadVideo() async {
    final picker = ImagePicker();

    final file = await picker.pickVideo(
      source: ImageSource.gallery,
    );

    if (file == null) return;

    final captionController = TextEditingController();

    final caption = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        title: const Text('Video caption'),
        content: TextField(
          controller: captionController,
          decoration: const InputDecoration(
            hintText: 'Write a caption',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(
              context,
              captionController.text.trim(),
            ),
            child: const Text('Post'),
          ),
        ],
      ),
    );

    captionController.dispose();

    if (caption == null) return;

    setState(() => uploading = true);

    try {
      final bytes = await File(file.path).readAsBytes();
      final path =
          '$myId/${DateTime.now().millisecondsSinceEpoch}_${file.name}';

      await db.storage.from('VIDEOS').uploadBinary(
        path,
        bytes,
        fileOptions: const FileOptions(
          contentType: 'video/mp4',
          upsert: false,
        ),
      );

      final videoUrl = db.storage.from('VIDEOS').getPublicUrl(path);

      await db.from('videos').insert({
        'user_id': myId,
        'video_url': videoUrl,
        'caption': caption,
      });

      showMessage('Video posted');
      if (mounted) setState(() {});
    } catch (e) {
      showMessage('Video upload failed: $e');
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<List<Map<String, dynamic>>> loadVideos() async {
    final result = await db
        .from('videos')
        .select()
        .order('created_at', ascending: false)
        .limit(50);

    return List<Map<String, dynamic>>.from(result);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,
      floatingActionButton: FloatingActionButton(
        backgroundColor: green,
        onPressed: uploading ? null : uploadVideo,
        child: uploading
            ? const CircularProgressIndicator(color: Colors.black)
            : const Icon(Icons.add, color: Colors.black),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: loadVideos(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: 

              const CircularProgressIndicator(color: green),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          final videos = snapshot.data ?? [];

          if (videos.isEmpty) {
            return const Center(
              child: Text(
                'No videos yet. Tap + to post a video.',
                style: TextStyle(color: Colors.white),
              ),
            );
          }

          return ListView.builder(
            itemCount: videos.length,
            itemBuilder: (context, index) {
              final video = videos[index];

              return VideoCard(
                videoUrl: video['video_url'].toString(),
                caption: video['caption']?.toString() ?? '',
              );
            },
          );
        },
      ),
    );
  }
}

class VideoCard extends StatefulWidget {
  final String videoUrl;
  final String caption;

  const VideoCard({
    super.key,
    required this.videoUrl,
    required this.caption,
  });

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  late final VideoPlayerController controller;
  bool ready = false;
  bool failed = false;

  @override
  void initState() {
    super.initState();

    controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    );

    controller.initialize().then((_) {
      if (mounted) {
        setState(() => ready = true);
      }
    }).catchError((_) {
      if (mounted) {
        setState(() => failed = true);
      }
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      color: panel,
      margin: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (ready)
            AspectRatio(
              aspectRatio: controller.value.aspectRatio > 0
                  ? controller.value.aspectRatio
                  : 16 / 9,
              child: VideoPlayer(controller),
            )
          else
            SizedBox(
              height: 220,
              child: Center(
                child: failed
                    ? const Text('Could not load video')
                    : const CircularProgressIndicator(
                        color: green,
                      ),
              ),
            ),
          Row(
            children: [
              IconButton(
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause
                      : Icons.play_arrow,
                  color: green,
                ),
                onPressed: ready
                    ? () {
                        if (controller.value.isPlaying) {
                          controller.pause();
                        } else {
                          controller.play();
                        }
                        setState(() {});
                      }
                    : null,
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(8),
                  child: Text(widget.caption),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final username = TextEditingController();
  final fullName = TextEditingController();
  final bio = TextEditingController();

  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final user = db.auth.currentUser;
      if (user == null) return;

      final result = await db
          .from('profiles')
          .select()
          .eq('id', user.id)
          .maybeSingle();

      if (result != null) {
        username.text = result['username']?.toString() ?? '';
        fullName.text = result['full_name']?.toString() ?? '';
        bio.text = result['bio']?.toString() ?? '';
      }
    } catch (e) {
      showMessage('Profile loading failed: $e');
    } finally {
      if (mounted) {
        setState(() => loading = false);
      }
    }
  }

  Future<void> saveProfile() async {
    final user = db.auth.currentUser;

    if (user == null) {
      showMessage('Please login first');
      return;
    }

    if (username.text.trim().isEmpty) {
      showMessage('Username is required');
      return;
    }

    setState(() => saving = true);

    try {
      await db.from('profiles').upsert({
        'id': user.id,
        'username': username.text.trim(),
        'full_name': fullName.text.trim(),
        'bio': bio.text.trim(),
      });

      showMessage('Profile saved');
    } catch (e) {
      showMessage('Save failed: $e');
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  void dispose() {
    username.dispose();
    fullName.dispose();
    bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: green),
      );
    }

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        const CircleAvatar(
          radius: 48,
          backgroundColor: panel,
          child: Icon(
            Icons.person,
            color: green,
            size: 55,
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: username,
          decoration: const InputDecoration(
            labelText: 'Username',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: fullName,
          decoration: const InputDecoration(
            labelText: 'Full name',
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: bio,
          maxLines: 3,
          decoration: const InputDecoration(
            labelText: 'Bio',
          ),
        ),
        const SizedBox(height: 20),
        ElevatedButton(
          onPressed: saving ? null : saveProfile,
          child: Text(
            saving ? 'Saving...' : 'SAVE PROFILE',
          ),
        ),
      ],
    );
  }
}
