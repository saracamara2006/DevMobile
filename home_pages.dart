// lib/screens/home_pages.dart
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../services/notification_service.dart'; // Import du service notification

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});
  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int index = 0;
  final pages = const [
    EventListPage(),
    ProfilPage(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: index,
        onTap: (i) => setState(() => index = i),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: "Événements"),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: "Profil"),
        ],
      ),
    );
  }
}

class EventListPage extends StatefulWidget {
  const EventListPage({super.key});
  @override
  State<EventListPage> createState() => _EventListPageState();
}

class _EventListPageState extends State<EventListPage> {
  final Set<String> _seenIds = {};
  StreamSubscription<QuerySnapshot>? _sub;

  @override
  void initState() {
    super.initState();
    _sub = FirebaseFirestore.instance.collection('evenements').snapshots().listen((snap) {
      for (final doc in snap.docs) {
        if (!_seenIds.contains(doc.id)) {
          final data = doc.data();
          final title = data['titre'] ?? 'Nouvel événement';
          final desc = (data['description'] ?? '').toString();
          NotificationService().showNotification(
            title: 'Nouveau: $title',
            body: desc.isNotEmpty ? (desc.length > 80 ? '${desc.substring(0, 80)}...' : desc) : null,
          );
          _seenIds.add(doc.id);
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stream = FirebaseFirestore.instance.collection('evenements').orderBy('date', descending: true).snapshots();
    return Scaffold(
      appBar: AppBar(title: const Text("Événements")),
      body: StreamBuilder<QuerySnapshot>(
        stream: stream,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text("Erreur: ${snapshot.error}"));
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Aucun événement"));

          final docs = snapshot.data!.docs;
          for (final d in docs) { _seenIds.add(d.id); }

          return ListView.builder(
            itemCount: docs.length,
            itemBuilder: (context, i) {
              final doc = docs[i];
              final data = doc.data() as Map<String, dynamic>;
              return ListTile(
                leading: data['imageUrl'] != null && (data['imageUrl'] as String).isNotEmpty
                    ? Image.network(data['imageUrl'], width: 50, height: 50, fit: BoxFit.cover, errorBuilder: (_,__,___) => const Icon(Icons.broken_image))
                    : const Icon(Icons.event),
                title: Text(data['titre'] ?? ""),
                subtitle: Text(data['description'] ?? ""),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => EventDetailPage(eventId: doc.id, data: data))),
              );
            },
          );
        },
      ),
    );
  }
}

class EventDetailPage extends StatelessWidget {
  final String eventId;
  final Map<String, dynamic> data;
  const EventDetailPage({super.key, required this.eventId, required this.data});

  @override
  Widget build(BuildContext context) {
    final timestamp = data['date'];
    String dateText = '';
    if (timestamp is Timestamp) {
      final dt = timestamp.toDate();
      dateText = '${dt.day}/${dt.month}/${dt.year} ${dt.hour}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return Scaffold(
      appBar: AppBar(title: Text(data['titre'] ?? "Détail")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((data['imageUrl'] ?? "") != "")
              Center(child: Image.network(data['imageUrl'], width: double.infinity, height: 200, fit: BoxFit.cover)),
            const SizedBox(height: 16),
            Text(data['titre'] ?? "", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (dateText.isNotEmpty) Text("Date : $dateText"),
            const SizedBox(height: 12),
            Text(data['description'] ?? ""),
          ],
        ),
      ),
    );
  }
}

class ProfilPage extends StatelessWidget {
  const ProfilPage({super.key});
  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    return Scaffold(
      appBar: AppBar(title: const Text("Profil"), actions: [
        IconButton(onPressed: () => FirebaseAuth.instance.signOut(), icon: const Icon(Icons.logout))
      ]),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(user?.displayName ?? "Utilisateur"),
            Text(user?.email ?? ""),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AjouterEvenementPage())),
              child: const Text("Créer un événement"),
            )
          ],
        ),
      ),
    );
  }
}

class AjouterEvenementPage extends StatefulWidget {
  const AjouterEvenementPage({super.key});
  @override
  State<AjouterEvenementPage> createState() => _AjouterEvenementPageState();
}

class _AjouterEvenementPageState extends State<AjouterEvenementPage> {
  final TextEditingController titre = TextEditingController();
  final TextEditingController description = TextEditingController();
  Uint8List? imageBytes;
  bool submitting = false;

  @override
  void dispose() { titre.dispose(); description.dispose(); super.dispose(); }

  Future<void> pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 600, imageQuality: 50);
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() => imageBytes = bytes);
    }
  }

  Future<void> publier() async {
    if (titre.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Titre obligatoire")));
      return;
    }
    if (submitting) return;
    setState(() => submitting = true);
    try {
      String? imageUrl;
      if (imageBytes != null) {
        final ref = FirebaseStorage.instance.ref().child("events/${DateTime.now().millisecondsSinceEpoch}.jpg");
        await ref.putData(imageBytes!);
        imageUrl = await ref.getDownloadURL();
      }
      await FirebaseFirestore.instance.collection('evenements').add({
        "titre": titre.text.trim(),
        "description": description.text.trim(),
        "imageUrl": imageUrl ?? "",
        "userId": FirebaseAuth.instance.currentUser?.uid,
        "date": Timestamp.now(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Publié !")));
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: $e")));
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Nouvel événement")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: titre, decoration: const InputDecoration(labelText: "Titre")),
            TextField(controller: description, decoration: const InputDecoration(labelText: "Description")),
            const SizedBox(height: 20),
            TextButton(onPressed: pickImage, child: const Text("Choisir image")),
            if (imageBytes != null) Image.memory(imageBytes!, height: 150),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: submitting ? null : publier,
              child: submitting ? const CircularProgressIndicator() : const Text("Publier"),
            ),
          ],
        ),
      ),
    );
  }
}