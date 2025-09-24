import 'package:flutter/material.dart';
import 'package:local_auth/local_auth.dart';

class TestIDPage extends StatefulWidget {
  const TestIDPage({super.key});

  @override
  State<TestIDPage> createState() => _TestIDPageState();
}

class _TestIDPageState extends State<TestIDPage> {
  final LocalAuthentication auth = LocalAuthentication();
  String _status = "Non authentifié";

  Future<void> _authentifier() async {
    bool authenticated = false;
    try {
      authenticated = await auth.authenticate(
        localizedReason: 'Scannez votre empreinte pour pointer',
        options: const AuthenticationOptions(biometricOnly: true),
      );
    } catch (e) {
      print("Erreur auth: $e");
    }

    setState(() {
      _status = authenticated ? "Authentifié ✅" : "Échec ❌";
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Test Biométrie")),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                _status,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(height: 30),
              ElevatedButton(
                onPressed: _authentifier,
                child: const Text("Scanner empreinte / Face ID"),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
