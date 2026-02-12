// lib/screens/auth_pages.dart
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class PageAccueil extends StatelessWidget {
  const PageAccueil({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Text("Campus Life", style: TextStyle(fontSize: 30)),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const ConnecterPage())),
              child: const Text("Se connecter"),
            ),
            TextButton(
              onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const InscrirePage())),
              child: const Text("Créer un compte"),
            )
          ],
        ),
      ),
    );
  }
}

class InscrirePage extends StatefulWidget {
  const InscrirePage({super.key});
  @override
  State<InscrirePage> createState() => _InscrirePageState();
}

class _InscrirePageState extends State<InscrirePage> {
  final email = TextEditingController();
  final password = TextEditingController();
  final username = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    username.dispose();
    super.dispose();
  }

  Future<void> inscrire() async {
    if (loading) return;
    if (username.text.trim().isEmpty || email.text.trim().isEmpty || password.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Tous les champs sont obligatoires")));
      return;
    }
    setState(() => loading = true);
    try {
      UserCredential user = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );
      await user.user!.updateDisplayName(username.text.trim());
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Inscription réussie")));
      await Future.delayed(const Duration(seconds: 1));
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "Erreur")));
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur : $e")));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Inscription")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: username, decoration: const InputDecoration(labelText: "Nom")),
            TextField(controller: email, decoration: const InputDecoration(labelText: "Email")),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: "Mot de passe")),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: loading ? null : inscrire,
              child: loading ? const CircularProgressIndicator() : const Text("S'inscrire"),
            )
          ],
        ),
      ),
    );
  }
}

class ConnecterPage extends StatefulWidget {
  const ConnecterPage({super.key});
  @override
  State<ConnecterPage> createState() => _ConnecterPageState();
}

class _ConnecterPageState extends State<ConnecterPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> connecter() async {
    if (loading) return;
    setState(() => loading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Connexion réussie")));
      await Future.delayed(const Duration(seconds: 1));
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message ?? "Erreur")));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Connexion")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            TextField(controller: email, decoration: const InputDecoration(labelText: "Email")),
            TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: "Mot de passe")),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: loading ? null : connecter,
              child: loading ? const CircularProgressIndicator() : const Text("Se connecter"),
            )
          ],
        ),
      ),
    );
  }
}