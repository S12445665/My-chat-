
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const green = Color(0xFF00C853);
const black = Color(0xFF080808);
const panel = Color(0xFF171717);

final db = Supabase.instance.client;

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
      title: 'MY CHAT',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: black,
        colorScheme: const ColorScheme.dark(primary: green),
        appBarTheme: const AppBarTheme(backgroundColor: black),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final pages = [
      const AddPeoplePage(),
      const MessagesPage(),
      const VideosPage(),
      const ProfilePage(),
    ];

    final icons = [
      Icons.people,
      Icons.chat,
      Icons.video_library,
      Icons.person,
    ];

    final names = [
      'Add People',
      'Messages',
      'Videos',
      'Profile',
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'MY CHAT',
          style: TextStyle(
            color: green,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: pages.length,
        gridDelegate:
            const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          childAspectRatio: 1.15,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
        ),
        itemBuilder: (context, index) {
          return Card(
            color: panel,
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => pages[index],
                  ),
                );
              },
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icons[index], color: green, size: 42),
                  const SizedBox(height: 12),
                  Text(
                    names[index],
                    style: const TextStyle(fontSize: 17),
                  ),
                ],
              ),
            ),
          );
        },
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
  List<Map<String, dynamic>> people = [];
  bool loading = false;
  String message = '';

  Future<void> findPeople() async {
    final user = db.auth.currentUser;
    if (user == null) {
      setState(() => message = 'Please sign in first.');
      return;
    }

    if (search.text.trim().isEmpty) {
      setState(() => message = 'Enter a username.');
      return;
    }

    setState(() {
      loading = true;
      message = '';
    });

    try {
      final result = await db
          .from('profiles')
          .select('id, username, full_name')
          .neq('id', user.id)
          .ilike('username', '%${search.text.trim()}%')
          .limit(30);

      setState(() {
        people = List<Map<String, dynamic>>.from(result);
        if (people.isEmpty) message = 'No users found.';
      });
    } catch (e) {
      setState(() => message = 'Search failed: $e');
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> addPerson(String id) async {
    final user = db.auth.currentUser;
    if (user == null) return;

    try {
      await db.from('friend_requests').insert({
        'sender_id': user.id,
        'receiver_id': id,
        'status': 'pending',
      });

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Friend request sent!')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Request already sent or failed.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add People')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: search,
              onSubmitted: (_) => findPeople(),
              decoration: InputDecoration(
                hintText: 'Search username',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search, color: green),
                  onPressed: findPeople,
                ),
                filled: true,
                fillColor: panel,
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const CircularProgressIndicator(color: green),
            if (message.isNotEmpty) Text(message),
            Expanded(
              child: ListView.builder(
                itemCount: people.length,
                itemBuilder: (context, index) {
                  final p = people[index];
                  return Card(
                    color: panel,
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: green,
                        child: Icon(Icons.person, color: black),
                      ),
                      title: Text(
                        p['full_name']?.toString().isNotEmpty == true
                            ? p['full_name'].toString()
                            : p['username'].toString(),
                      ),
                      subtitle: Text('@${p['username']}'),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.person_add,
                          color: green,
                        ),
                        onPressed: () =>
                            addPerson(p['id'].toString()),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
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
  final search = TextEditingController();
  List<Map<String, dynamic>> people = [];
  bool loading = false;

  Future<void> findPeople() async {
    final user = db.auth.currentUser;
    if (user == null) return;

    setState(() => loading = true);

    try {
      final result = await db
          .from('profiles')
          .select('id, username, full_name')
          .neq('id', user.id)
          .ilike('username', '%${search.text.trim()}%')
          .limit(30);

      setState(() {
        people = List<Map<String, dynamic>>.from(result);
      });
    } catch (e) {
      showMessage('Could not find users.');
    } finally {
      setState(() => loading = false);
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
    return Scaffold(
      appBar: AppBar(title: const Text('Messages')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: search,
              onSubmitted: (_) => findPeople(),
              decoration: InputDecoration(
                hintText: 'Find a person by username',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search, color: green),
                  onPressed: findPeople,
                ),
                filled: true,
                fillColor: panel,
              ),
            ),
            const SizedBox(height: 12),
            if (loading)
              const CircularProgressIndicator(color: green),
            Expanded(
              child: ListView.builder(
                itemCount: people.length,
                itemBuilder: (context, index) {
                  final p = people[index];
                  return ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: green,
                      child: Icon(Icons.person, color: black),
                    ),
                    title: Text(
                      p['full_name']?.toString().isNotEmpty == true
                          ? p['full_name'].toString()
                          : p['username'].toString(),
                    ),
                    subtitle: Text('@${p['username']}'),
                    trailing: const Icon(
                      Icons.arrow_forward_ios,
                      color: green,
                    ),
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ChatPage(
                            receiverId: p['id'].toString(),
                            receiverName:
                                p['username']?.toString() ?? 'User',
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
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
  final message = TextEditingController();
  List<Map<String, dynamic>> messages = [];
  bool loading = false;

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  Future<void> loadMessages() async {
    final user = db.auth.currentUser;
    if (user == null) return;

    setState(() => loading = true);

    try {
      final result = await db
          .from('messages')
          .select()
          .or(
            'and(sender_id.eq.${user.id},receiver_id.eq.${widget.receiverId}),'
            'and(sender_id.eq.${widget.receiverId},receiver_id.eq.${user.id})',
          )
          .order('created_at');

      setState(() {
        messages = List<Map<String, dynamic>>.from(result);
      });
    } catch (e) {
      showMessage('Could not load messages.');
    } finally {
      setState(() => loading = false);
    }
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> sendMessage() async {
    final user = db.auth.currentUser;
    final text = message.text.trim();

    if (user == null || text.isEmpty) return;

    try {
      await db.from('messages').insert({
        'sender_id': user.id,
        'receiver_id': widget.receiverId,
        'content': text,
      });

      message.clear();
      await loadMessages();
    } catch (e) {
      showMessage('Message could not be sent.');
    }
  }

  @override
  void dispose() {
    message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final myId = db.auth.currentUser?.id;

    return Scaffold(
      appBar: AppBar(title: Text(widget.receiverName)),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(
                    child: CircularProgressIndicator(color: green),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) {
                      final m = messages[index];
                      final mine = m['sender_id'] == myId;

                      return Align(
                        alignment: mine
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 5),
                          padding: const EdgeInsets.all(12),
                          constraints: const BoxConstraints(maxWidth: 280),
                          decoration: BoxDecoration(
                            color: mine ? green : panel,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text(
                            m['content']?.toString() ?? '',
                            style: TextStyle(
                              color: mine ? black : Colors.white,
                            ),
                          ),
                        ),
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
                    controller: message,
                    decoration: InputDecoration(
                      hintText: 'Write a message...',
                      filled: true,
                      fillColor: panel,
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

// VIDEOS

class VideosPage extends StatefulWidget {
  const VideosPage({super.key});

  @override
  State<VideosPage> createState() => _VideosPageState();
}

class _VideosPageState extends State<VideosPage> {
  List<Map<String, dynamic>> videos = [];
  bool loading = false;
  bool uploading = false;

  @override
  void initState() {
    super.initState();
    loadVideos();
  }

  void showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  Future<void> loadVideos() async {
    setState(() => loading = true);

    try {
      final result = await db
          .from('videos')
          .select()
          .order('created_at', ascending: false)
          .limit(50);

      setState(() {
        videos = List<Map<String, dynamic>>.from(result);
      });
    } catch (e) {
      showMessage('Could not load videos.');
    } finally {
      setState(() => loading = false);
    }
  }

  Future<void> uploadVideo() async {
    final user = db.auth.currentUser;

    if (user == null) {
      showMessage('Please sign in first.');
      return;
    }

    final picked = await ImagePicker().pickVideo(
      source: ImageSource.gallery,
      maxDuration: const Duration(minutes: 3),
    );

    if (picked == null) return;

    setState(() => uploading = true);

    try {
      final file = File(picked.path);
      final path =
          '${user.id}/${DateTime.now().millisecondsSinceEpoch}.mp4';

      await db.storage.from('VIDEOS').upload(
        path,
        file,
        fileOptions: const FileOptions(
          contentType: 'video/mp4',
          upsert: false,
        ),
      );

      final videoUrl = db.storage.from('VIDEOS').getPublicUrl(path);

      await db.from('videos').insert({
        'user_id': user.id,
        'video_url': videoUrl,
        'caption': '',
      });

      showMessage('Video uploaded!');
      await loadVideos();
    } catch (e) {
      showMessage('Upload failed. Check video permissions and storage.');
    } finally {
      setState(() => uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Videos'),
        actions: [
          IconButton(
            onPressed: loadVideos,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: green,
        foregroundColor: black,
        onPressed: uploading ? null : uploadVideo,
        child: uploading
            ? const CircularProgressIndicator(color: black)
            : const Icon(Icons.add),
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: green),
            )
          : videos.isEmpty
              ? const Center(child: Text('No videos yet.'))
              : ListView.builder(
                  itemCount: videos.length,
                  itemBuilder: (context, index) {
                    final video = videos[index];
                    return VideoCard(
                      url: video['video_url'].toString(),
                      caption: video['caption']?.toString() ?? '',
                    );
                  },
                ),
    );
  }
}

class VideoCard extends StatefulWidget {
  final String url;
  final String caption;

  const VideoCard({
    super.key,
    required this.url,
    required this.caption,
  });

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  late VideoPlayerController controller;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.url),
    )..initialize().then((_) {
        if (mounted) setState(() => ready = true);
      }).catchError((_) {});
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
        children: [
          if (ready)
            AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            )
          else
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(color: green),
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
                        setState(() {
                          controller.value.isPlaying
                              ? controller.pause()
                              : controller.play();
                        });
                      }
                    : null,
              ),
              Expanded(child: Text(widget.caption)),
            ],
          ),
        ],
      ),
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
  late VideoPlayerController controller;
  bool ready = false;

  @override
  void initState() {
    super.initState();
    controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.videoUrl),
    )..initialize().then((_) {
        if (mounted) {
          setState(() => ready = true);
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
      margin: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (ready)
            AspectRatio(
              aspectRatio: controller.value.aspectRatio,
              child: VideoPlayer(controller),
            )
          else
            const SizedBox(
              height: 220,
              child: Center(
                child: CircularProgressIndicator(
                  color: green,
                ),
              ),
            ),
          Row(
            children: [
              IconButton(
                onPressed: ready
                    ? () {
                        setState(() {
                          controller.value.isPlaying
                              ? controller.pause()
                              : controller.play();
                        });
                      }
                    : null,
                icon: Icon(
                  controller.value.isPlaying
                      ? Icons.pause
                      : Icons.play_arrow,
                  color: green,
                ),
              ),
              Expanded(child: Text(widget.caption)),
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
  final bioController = TextEditingController();

  bool loading = true;
  bool saving = false;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    try {
      final data = await db
          .from('profiles')
          .select()
          .eq('id', myId)
          .maybeSingle();

      if (data != null) {
        username.text = data['username'] ?? '';
        fullName.text = data['full_name'] ?? '';
        bioController.text = data['bio'] ?? '';
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Profile error: $e')),
        );
      }
    }

    if (mounted) setState(() => loading = false);
  }

  Future<void> saveProfile() async {
    setState(() => saving = true);

    try {
      await db.from('profiles').upsert({
        'id': myId,
        'username': username.text.trim(),
        'full_name': fullName.text.trim(),
        'bio': bioController.text.trim(),
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile saved successfully')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Save error: $e')),
        );
      }
    }

    if (mounted) setState(() => saving = false);
  }

  @override
  void dispose() {
    username.dispose();
    fullName.dispose();
    bioController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Scaffold(
        backgroundColor: black,
        body: Center(
          child: CircularProgressIndicator(color: green),
        ),
      );
    }

    return Scaffold(
      backgroundColor: black,
      appBar: AppBar(
        title: const Text('My Profile'),
        backgroundColor: black,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const CircleAvatar(
            radius: 48,
            backgroundColor: green,
            child: Icon(
              Icons.person,
              size: 55,
              color: black,
            ),
          ),
          const SizedBox(height: 25),
          TextField(
            controller: fullName,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Full name',
            ),
          ),
          TextField(
            controller: username,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              labelText: 'Username',
            ),
          ),
          TextField(
            controller: bioController,
            style: const TextStyle(color: Colors.white),
            maxLines: 3,
            decoration: const InputDecoration(
              labelText: 'Bio',
            ),
          ),
          const SizedBox(height: 25),
          ElevatedButton(
            onPressed: saving ? null : saveProfile,
            style: ElevatedButton.styleFrom(
              backgroundColor: green,
              foregroundColor: black,
            ),
            child: Text(
              saving ? 'Saving...' : 'Save Profile',
            ),
          ),
        ],
      ),
    );
  }
}
