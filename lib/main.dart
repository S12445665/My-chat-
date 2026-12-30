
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
          child: Text(
            'Supabase configuration is missing.',
            style: TextStyle(color: Colors.white),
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
        primaryColor: green,
        colorScheme: const ColorScheme.dark(
          primary: green,
          secondary: green,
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
            borderSide: BorderSide.none,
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

// LOGIN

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

  Future<void> authenticate() async {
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

        message('Account created. Check your email.');
      } else {
        await db.auth.signInWithPassword(
          email: email.text.trim(),
          password: password.text,
        );
      }
    } catch (e) {
      message('Authentication error: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void message(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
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
      backgroundColor: black,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(
                  Icons.chat_bubble,
                  color: green,
                  size: 75,
                ),
                const SizedBox(height: 12),
                const Text(
                  'MY CHAT',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    color: green,
                  ),
                ),
                const SizedBox(height: 35),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.email),
                  ),
                ),
                const SizedBox(height: 15),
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
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: green,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: loading ? null : authenticate,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.black,
                          )
                        : Text(
                            signup ? 'CREATE ACCOUNT' : 'LOGIN',
                          ),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    setState(() => signup = !signup);
                  },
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
      ),
    );
  }
}

// HOME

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
    AIPage(),
    ProfilePage(),
  ];

  final titles = const [
    'Add People',
    'Messages',
    'Videos',
    'MY CHAT AI',
    'Profile',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'MY CHAT • ${titles[selected]}',
          style: const TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
          ),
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
      body: IndexedStack(
        index: selected,
        children: pages,
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: panel,
        indicatorColor: green.withValues(alpha: 0.2),
        selectedIndex: selected,
        onDestinationSelected: (index) {
          setState(() => selected = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.person_add_alt_1),
            label: 'People',
          ),
          NavigationDestination(
            icon: Icon(Icons.chat),
            label: 'Messages',
          ),
          NavigationDestination(
            icon: Icon(Icons.play_circle),
            label: 'Videos',
          ),
          NavigationDestination(
            icon: Icon(Icons.smart_toy),
            label: 'AI',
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

// ADD PEOPLE

class AddPeoplePage extends StatefulWidget {
  const AddPeoplePage({super.key});

  @override
  State<AddPeoplePage> createState() => _AddPeoplePageState();
}

class _AddPeoplePageState extends State<AddPeoplePage> {
  final search = TextEditingController();

  List<Map<String, dynamic>> users = [];
  bool loading = false;

  Future<void> findPeople() async {
    final q = search.text.trim();

    if (q.isEmpty) {
      setState(() => users = []);
      return;
    }

    setState(() => loading = true);

    try {
      final result = await db
          .from('profiles')
          .select()
          .or('username.ilike.%$q%,email.ilike.%$q%')
          .neq('id', myId)
          .limit(30);

      if (mounted) {
        setState(() {
          users = List<Map<String, dynamic>>.from(result);
        });
      }
    } catch (e) {
      message('Search failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> sendRequest(String userId) async {
    try {
      await db.from('friend_requests').insert({
        'requester_id': myId,
        'receiver_id': userId,
        'status': 'pending',
      });

      message('Friend request sent');
    } catch (e) {
      message('Could not send request: $e');
    }
  }

  void message(String text) {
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
            onSubmitted: (_) => findPeople(),
            decoration: InputDecoration(
              hintText: 'Search by username or email',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: IconButton(
                icon: const Icon(
                  Icons.arrow_forward,
                  color: green,
                ),
                onPressed: findPeople,
              ),
            ),
          ),
        ),
        if (loading)
          const CircularProgressIndicator(color: green),
        Expanded(
          child: users.isEmpty
              ? const Center(
                  child: Text('Search for people to connect.'),
                )
              : ListView.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];

                    return ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: green,
                        child: Icon(
                          Icons.person,
                          color: Colors.black,
                        ),
                      ),
                      title: Text(
                        user['username']?.toString() ?? 'User',
                      ),
                      subtitle: Text(
                        user['email']?.toString() ?? '',
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.person_add,
                          color: green,
                        ),
                        onPressed: () {
                          sendRequest(user['id'].toString());
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}

// MESSAGES

class MessagesPage extends StatefulWidget {
  const MessagesPage({super.key});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  Future<List<Map<String, dynamic>>> loadMessages() async {
    final result = await db
        .from('messages')
        .select()
        .or('sender_id.eq.$myId,receiver_id.eq.$myId')
        .order('created_at', ascending: false)
        .limit(100);

    return List<Map<String, dynamic>>.from(result);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: loadMessages(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: green),
          );
        }

        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }

        final messages = snapshot.data ?? [];

        if (messages.isEmpty) {
          return const Center(
            child: Text(
              'No messages yet. Find people to start chatting.',
              textAlign: TextAlign.center,
            ),
          );
        }

        final contacts = <String>{};

        for (final item in messages) {
          final sender = item['sender_id'].toString();
          final receiver = item['receiver_id'].toString();

          contacts.add(sender == myId ? receiver : sender);
        }

        return ListView(
          children: contacts.map((id) {
            return ListTile(
              leading: const CircleAvatar(
                backgroundColor: green,
                child: Icon(Icons.person, color: Colors.black),
              ),
              title: Text('User ${id.substring(0, 6)}'),
              subtitle: const Text('Open conversation'),
              trailing: const Icon(
                Icons.arrow_forward,
                color: green,
              ),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatPage(receiverId: id),
                  ),
                );
              },
            );
          }).toList(),
        );
      },
    );
  }
}

class ChatPage extends StatefulWidget {
  final String receiverId;

  const ChatPage({
    super.key,
    required this.receiverId,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  bool sending = false;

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
    final text = controller.text.trim();

    if (text.isEmpty || sending) return;

    setState(() => sending = true);

    try {
      await db.from('messages').insert({
        'sender_id': myId,
        'receiver_id': widget.receiverId,
        'content': text,
      });

      controller.clear();

      if (mounted) setState(() {});
    } catch (e) {
      showMessage('Message failed: $e');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,
      appBar: AppBar(title: const Text('Chat')),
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
                  return Center(
                    child: Text('Error: ${snapshot.error}'),
                  );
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
                        constraints: const BoxConstraints(
                          maxWidth: 280,
                        ),
                        decoration: BoxDecoration(
                          color: mine ? green : panel,
                          borderRadius: BorderRadius.circular(14),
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
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        hintText: 'Write a message...',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: sending ? null : sendMessage,
                    icon: const Icon(Icons.send, color: green),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// VIDEOS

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

    if (file == null || !mounted) return;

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

    if (caption == null || !mounted) return;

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

      final videoUrl =
          db.storage.from('VIDEOS').getPublicUrl(path);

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
              child: CircularProgressIndicator(color: green),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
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
      if (mounted) setState(() => ready = true);
    }).catchError((_) {
      if (mounted) setState(() => failed = true);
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
                  : 9 / 16,
              child: GestureDetector(
                onTap: () {
                  if (controller.value.isPlaying) {
                    controller.pause();
                  } else {
                    controller.play();
                  }
                  setState(() {});
                },
                child: VideoPlayer(controller),
              ),
            )
          else if (failed)
            const SizedBox(
              height: 220,
              child: Center(
                child: Text('Video could not be loaded'),
              ),
            )
          else
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(color: green),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(widget.caption),
          ),
        ],
      ),
    );
  }
}

// MY CHAT AI

class AIPage extends StatefulWidget {
  const AIPage({super.key});

  @override
  State<AIPage> createState() => _AIPageState();
}

class _AIPageState extends State<AIPage> {
  final controller = TextEditingController();
  final List<Map<String, String>> chats = [];
  bool loading = false;

  Future<void> sendMessage() async {
    final text = controller.text.trim();

    if (text.isEmpty || loading) return;

    controller.clear();

    setState(() {
      chats.add({
        'role': 'user',
        'content': text,
      });
      loading = true;
    });

    try {
      final history = chats
          .map((item) => {
                'role': item['role'],
                'content': item['content'],
              })
          .toList();

      final response = await db.functions.invoke(
        'my-chat-ai',
        body: {
          'message': text,
          'history': history,
        },
      );

      if (response.status != 200) {
        throw Exception('AI service returned an error');
      }

      final data = response.data;

      if (data is! Map || data['reply'] == null) {
        throw Exception('Invalid AI response');
      }

      if (!mounted) return;

      setState(() {
        chats.add({
          'role': 'assistant',
          'content': data['reply'].toString(),
        });
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        chats.add({
          'role': 'assistant',
          'content': 'AI connection failed. Please try again.',
        });
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('AI error: $e')),
      );
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  void clearChat() {
    setState(() => chats.clear());
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: black,
      appBar: AppBar(
        title: const Text(
          'MY CHAT AI',
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            onPressed: chats.isEmpty || loading ? null : clearChat,
          ),
        ],
      ),
      body: Column(
        children: [
          if (chats.isEmpty)
            const Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.smart_toy,
                      size: 75,
                      color: green,
                    ),
                    SizedBox(height: 18),
                    Text(
                      'Welcome to MY CHAT AI',
                      style: TextStyle(
                        color: green,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 10),
                    Text(
                      'Ask questions, write messages and translate.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.all(12),
                itemCount: chats.length,
                itemBuilder: (context, index) {
                  final item = chats[index];
                  final mine = item['role'] == 'user';

                  return Align(
                    alignment: mine
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      padding: const EdgeInsets.all(13),
                      constraints: const BoxConstraints(maxWidth: 290),
                      decoration: BoxDecoration(
                        color: mine ? green : panel,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Text(
                        item['content'] ?? '',
                        style: TextStyle(
                          color: mine ? Colors.black : Colors.white,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (loading)
            const Padding(
              padding: EdgeInsets.all(8),
              child: CircularProgressIndicator(color: green),
            ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => sendMessage(),
                      decoration: const InputDecoration(
                        hintText: 'Ask MY CHAT AI...',
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: loading ? null : sendMessage,
                    icon: const Icon(Icons.send, color: green),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// PROFILE

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final username = TextEditingController();
  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final result = await db
          .from('profiles')
          .select()
          .eq('id', myId)
          .maybeSingle();

      if (result != null) {
        username.text = result['username']?.toString() ?? '';
      }
    } catch (e) {
      showMessage('Profile loading failed: $e');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> saveProfile() async {
    if (username.text.trim().isEmpty) {
      showMessage('Enter a username');
      return;
    }

    setState(() => saving = true);

    try {
      await db.from('profiles').upsert({
        'id': myId,
        'username': username.text.trim(),
        'email': db.auth.currentUser?.email,
      });

      showMessage('Profile saved');
    } catch (e) {
      showMessage('Profile save failed: $e');
    } finally {
      if (mounted) setState(() => saving = false);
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
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(
        child: CircularProgressIndicator(color: green),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const CircleAvatar(
            radius: 48,
            backgroundColor: green,
            child: Icon(
              Icons.person,
              size: 55,
              color: Colors.black,
            ),
          ),
          const SizedBox(height: 18),
          Text(db.auth.currentUser?.email ?? ''),
          const SizedBox(height: 25),
          TextField(
            controller: username,
            decoration: const InputDecoration(
              labelText: 'Username',
              prefixIcon: Icon(Icons.person),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.black,
              ),
              onPressed: saving ? null : saveProfile,
              child: saving
                  ? const CircularProgressIndicator(
                      color: Colors.black,
                    )
                  : const Text('SAVE PROFILE'),
            ),
          ),
        ],
      ),
    );
  }
}
