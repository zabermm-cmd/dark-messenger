import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

const neon = Color(0xFF00D69A);
const bg = Color(0xFF080B0A);
const panel = Color(0xFF121816);

final auth = FirebaseAuth.instance;
final db = FirebaseFirestore.instance;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.android,
  );
  runApp(const DarkMessenger());
}

class DarkMessenger extends StatelessWidget {
  const DarkMessenger({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'DARK MESSENGER',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
          primary: neon,
          surface: panel,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: bg,
          foregroundColor: neon,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: panel,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: neon),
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
    return StreamBuilder<User?>(
      stream: auth.userChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingScreen();
        }

        final user = snapshot.data;

        if (user != null && user.emailVerified) {
          return const HomeScreen();
        }

        // Unverified users stay on LoginScreen.
        // Never sign out inside build().
        return const LoginScreen();
      },
    );
  }
}

class LoadingScreen extends StatelessWidget {
  const LoadingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(color: neon),
      ),
    );
  }
}

String authError(FirebaseAuthException e) {
  switch (e.code) {
    case 'email-already-in-use':
      return 'This email is already registered.';
    case 'invalid-email':
      return 'Invalid email address.';
    case 'weak-password':
      return 'Please choose a stronger password.';
    case 'user-not-found':
    case 'wrong-password':
    case 'invalid-credential':
      return 'Incorrect email or password.';
    case 'too-many-requests':
      return 'Too many attempts. Try again later.';
    case 'network-request-failed':
      return 'Internet connection problem.';
    default:
      return e.message ?? 'Authentication failed.';
  }
}

void showNotice(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message)),
  );
}

String normalizeUsername(String value) {
  return value.trim().toLowerCase();
}

bool validUsername(String value) {
  return RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch(value);
}

// LOGIN

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool hidePassword = true;
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showNotice(context, 'Enter email and password.');
      return;
    }

    setState(() => loading = true);

    try {
      final result = await auth.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await result.user!.reload();
      final current = auth.currentUser;

      if (current == null || !current.emailVerified) {
        await auth.signOut();
        if (mounted) {
          showNotice(context, 'Please verify your email first.');
        }
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) showNotice(context, authError(e));
    } catch (e) {
      if (mounted) showNotice(context, 'Login failed. Check internet.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                const Icon(Icons.lock_person, size: 75, color: neon),
                const SizedBox(height: 20),
                const Text(
                  'DARK MESSENGER',
                  style: TextStyle(
                    color: neon,
                    fontSize: 25,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Private conversations. Minimal data.',
                  style: TextStyle(color: Colors.white54),
                ),
                const SizedBox(height: 35),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.email),
                    hintText: 'Email Address',
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: password,
                  obscureText: hidePassword,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(Icons.lock),
                    hintText: 'Password',
                    suffixIcon: IconButton(
                      icon: Icon(
                        hidePassword
                            ? Icons.visibility
                            : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => hidePassword = !hidePassword);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 25),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: neon,
                      foregroundColor: Colors.black,
                    ),
                    onPressed: loading ? null : login,
                    child: loading
                        ? const CircularProgressIndicator(
                            color: Colors.black,
                          )
                        : const Text(
                            'LOGIN',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => const RegistrationScreen(),
                      ),
                    );
                  },
                  child: const Text(
                    'CREATE NEW ACCOUNT',
                    style: TextStyle(color: neon),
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

// REGISTRATION

class RegistrationScreen extends StatefulWidget {
  const RegistrationScreen({super.key});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final formKey = GlobalKey<FormState>();
  final username = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final confirmPassword = TextEditingController();

  bool hidePassword = true;
  bool hideConfirmPassword = true;
  bool loading = false;

  @override
  void dispose() {
    username.dispose();
    email.dispose();
    password.dispose();
    confirmPassword.dispose();
    super.dispose();
  }

  Future<void> createAccount() async {
    if (!formKey.currentState!.validate()) return;

    setState(() => loading = true);

    try {
      final credential = await auth.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      await credential.user!.updateDisplayName(username.text.trim());
      await credential.user!.sendEmailVerification();
      await auth.signOut();

      if (!mounted) return;

      showNotice(context, 'Account created! Verify your email first.');
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      if (mounted) showNotice(context, authError(e));
    } catch (e) {
      if (mounted) {
        debugPrint('REGISTRATION ERROR: $e');
        showNotice(context, 'Registration Error: $e');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('CREATE ACCOUNT')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Form(
              key: formKey,
              child: Column(
                children: [
                  const Icon(Icons.person_add_alt_1, size: 65, color: neon),
                  const SizedBox(height: 18),
                  const Text(
                    'JOIN DARK MESSENGER',
                    style: TextStyle(
                      color: neon,
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: username,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.person),
                      hintText: 'Username (3-20 letters, numbers or _) ',
                    ),
                    validator: (value) {
                      if (!validUsername(value ?? '')) {
                        return 'Use 3-20 letters, numbers or underscore';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.email),
                      hintText: 'Email Address',
                    ),
                    validator: (value) {
                      final v = value?.trim() ?? '';
                      if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                          .hasMatch(v)) {
                        return 'Enter a valid email address';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: password,
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock),
                      hintText: 'Password',
                      suffixIcon: IconButton(
                        icon: Icon(
                          hidePassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() => hidePassword = !hidePassword);
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                  TextFormField(
                    controller: confirmPassword,
                    obscureText: hideConfirmPassword,
                    decoration: InputDecoration(
                      prefixIcon: const Icon(Icons.lock_outline),
                      hintText: 'Confirm Password',
                      suffixIcon: IconButton(
                        icon: Icon(
                          hideConfirmPassword
                              ? Icons.visibility
                              : Icons.visibility_off,
                        ),
                        onPressed: () {
                          setState(() {
                            hideConfirmPassword = !hideConfirmPassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value != password.text) {
                        return 'Passwords do not match';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 25),
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: neon,
                        foregroundColor: Colors.black,
                      ),
                      onPressed: loading ? null : createAccount,
                      child: loading
                          ? const CircularProgressIndicator(
                              color: Colors.black,
                            )
                          : const Text(
                              'CREATE ACCOUNT',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text(
                      'BACK TO LOGIN',
                      style: TextStyle(color: neon),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// HOME AND USER PROFILE

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final searchController = TextEditingController();
  late Future<void> profileSetup;

  @override
  void initState() {
    super.initState();
    profileSetup = ensureProfile();
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  Future<void> ensureProfile() async {
    final user = auth.currentUser;
    if (user == null) return;

    final rawUsername = user.displayName?.trim() ?? '';
    if (!validUsername(rawUsername)) {
      throw Exception('Your account username is invalid. Contact support.');
    }

    final username = normalizeUsername(rawUsername);
    final profileRef = db.collection('users').doc(user.uid);
    final usernameRef = db.collection('usernames').doc(username);

    await db.runTransaction((transaction) async {
      final profile = await transaction.get(profileRef);
      final usernameDoc = await transaction.get(usernameRef);

      if (profile.exists) return;

      if (usernameDoc.exists &&
          usernameDoc.data()?['uid'] != user.uid) {
        throw Exception(
          'Username @$username is already taken. Please contact support.',
        );
      }

      if (!usernameDoc.exists) {
        transaction.set(usernameRef, {
          'uid': user.uid,
          'username': username,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      transaction.set(profileRef, {
        'uid': user.uid,
        'username': username,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> searchUser() async {
    final name = normalizeUsername(searchController.text);

    if (!validUsername(name)) {
      showNotice(context, 'Enter a valid username.');
      return;
    }

    try {
      final result = await db.collection('usernames').doc(name).get();

      if (!result.exists) {
        if (mounted) showNotice(context, 'User not found.');
        return;
      }

      final uid = result.data()?['uid'] as String?;
      if (uid == null || uid == auth.currentUser?.uid) {
        if (mounted) showNotice(context, 'This is your own username.');
        return;
      }

      final profile = await db.collection('users').doc(uid).get();
      if (!profile.exists || !mounted) {
        if (mounted) showNotice(context, 'User profile not found.');
        return;
      }

      final data = profile.data()!;
      final foundName = data['username']?.toString() ?? name;

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            backgroundColor: panel,
            title: const Text(
              'USER FOUND',
              style: TextStyle(color: neon),
            ),
            content: Text('@$foundName'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('CANCEL'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.pop(dialogContext);
                  await openChat(uid, foundName);
                },
                child: const Text('MESSAGE'),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (mounted) showNotice(context, 'Search failed. Check connection.');
    }
  }

  Future<void> openChat(String otherUid, String otherName) async {
    final myUid = auth.currentUser!.uid;
    final members = [myUid, otherUid]..sort();
    final chatId = '${members[0]}__${members[1]}';
    final chatRef = db.collection('chats').doc(chatId);

    try {
      await db.runTransaction((transaction) async {
        final chat = await transaction.get(chatRef);
        if (!chat.exists) {
          transaction.set(chatRef, {
            'members': members,
            'createdAt': FieldValue.serverTimestamp(),
            'lastMessage': '',
            'lastMessageAt': FieldValue.serverTimestamp(),
          });
        }
      });

      if (!mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ChatScreen(
            chatId: chatId,
            otherUid: otherUid,
            otherName: otherName,
          ),
        ),
      );
    } catch (e) {
      if (mounted) showNotice(context, 'Could not open chat.');
    }
  }

  Widget chatList() {
    final uid = auth.currentUser!.uid;

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: db
          .collection('chats')
          .where('members', arrayContains: uid)
          .orderBy('lastMessageAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Text('Could not load chats.', style: TextStyle(color: Colors.white54)),
          );
        }

        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: neon),
          );
        }

        final chats = snapshot.data!.docs;

        if (chats.isEmpty) {
          return const Center(
            child: Text(
              'NO CONVERSATIONS YET\nSearch a username to start chatting.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white54, height: 1.8),
            ),
          );
        }

        return ListView.builder(
          itemCount: chats.length,
          itemBuilder: (context, index) {
            final chat = chats[index];
            final members = List<String>.from(chat.data()['members'] ?? []);
            final otherUid = members.firstWhere(
              (id) => id != uid,
              orElse: () => '',
            );

            if (otherUid.isEmpty) return const SizedBox.shrink();

            return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              future: db.collection('users').doc(otherUid).get(),
              builder: (context, userSnapshot) {
                final userData = userSnapshot.data?.data();
                final name = userData?['username']?.toString() ?? 'User';
                final lastMessage =
                    chat.data()['lastMessage']?.toString() ?? '';

                return ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: panel,
                    child: Icon(Icons.person, color: neon),
                  ),
                  title: Text('@$name'),
                  subtitle: Text(
                    lastMessage.isEmpty ? 'Start conversation' : lastMessage,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54),
                  ),
                  trailing: const Icon(Icons.chevron_right, color: neon),
                  onTap: () => openChat(otherUid, name),
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = auth.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'DARK MESSENGER',
          style: TextStyle(color: neon, letterSpacing: 1.5),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: neon),
            onPressed: () async => auth.signOut(),
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: profileSetup,
        builder: (context, profileSnapshot) {
          if (profileSnapshot.connectionState == ConnectionState.waiting) {
            return const LoadingScreen();
          }

          if (profileSnapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'PROFILE SETUP FAILED\n${profileSnapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.orangeAccent),
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: searchController,
                        textInputAction: TextInputAction.search,
                        onSubmitted: (_) => searchUser(),
                        decoration: const InputDecoration(
                          prefixIcon: Icon(Icons.search),
                          hintText: 'Search username',
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: searchUser,
                      icon: const Icon(Icons.person_search),
                      style: IconButton.styleFrom(
                        backgroundColor: neon,
                        foregroundColor: Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Row(
                  children: [
                    const Icon(Icons.account_circle, color: neon),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '@${user?.displayName ?? 'User'}',
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ),
                    const Text(
                      'ONLINE',
                      style: TextStyle(color: neon, fontSize: 11),
                    ),
                  ],
                ),
              ),
              const Divider(color: Colors.white12),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'YOUR CONVERSATIONS',
                    style: TextStyle(
                      color: neon,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              Expanded(child: chatList()),
            ],
          );
        },
      ),
    );
  }
}

// PRIVATE CHAT

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String otherUid;
  final String otherName;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.otherUid,
    required this.otherName,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final messageController = TextEditingController();
  bool sending = false;

  @override
  void dispose() {
    messageController.dispose();
    super.dispose();
  }

  Future<void> sendMessage() async {
    final text = messageController.text.trim();
    if (text.isEmpty || sending) return;

    if (text.length > 4000) {
      showNotice(context, 'Message is too long.');
      return;
    }

    setState(() => sending = true);
    messageController.clear();

    try {
      final uid = auth.currentUser!.uid;
      final chatRef = db.collection('chats').doc(widget.chatId);

      await db.runTransaction((transaction) async {
        final chat = await transaction.get(chatRef);
        if (!chat.exists ||
            !List<String>.from(chat.data()?['members'] ?? []).contains(uid)) {
          throw Exception('Chat access denied.');
        }

        final messageRef = chatRef.collection('messages').doc();

        transaction.set(messageRef, {
          'senderId': uid,
          'text': text,
          'createdAt': FieldValue.serverTimestamp(),
        });

        transaction.update(chatRef, {
          'lastMessage': text,
          'lastMessageAt': FieldValue.serverTimestamp(),
        });
      });
    } catch (e) {
      messageController.text = text;
      if (mounted) showNotice(context, 'Message could not be sent.');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final myUid = auth.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('@${widget.otherName}', style: const TextStyle(color: neon)),
            const Text(
              'PRIVATE CONVERSATION',
              style: TextStyle(fontSize: 10, color: Colors.white54),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(
                    child: Text('Could not load messages.'),
                  );
                }

                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: neon),
                  );
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                  return const Center(
                    child: Text(
                      'YOUR PRIVATE CHAT STARTS HERE',
                      style: TextStyle(color: Colors.white38),
                    ),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(14),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final data = messages[index].data();
                    final mine = data['senderId'] == myUid;
                    final text = data['text']?.toString() ?? '';

                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.78,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 5),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: mine ? neon : panel,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Text(
                          text,
                          style: TextStyle(
                            color: mine ? Colors.black : Colors.white,
                            fontSize: 15,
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
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: messageController,
                      minLines: 1,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Write a message...',
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: sending ? null : sendMessage,
                    icon: sending
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : const Icon(Icons.send),
                    style: IconButton.styleFrom(
                      backgroundColor: neon,
                      foregroundColor: Colors.black,
                    ),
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
