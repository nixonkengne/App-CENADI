import 'package:flutter/material.dart';

// Imports des interfaces
import 'Interface_Admin.dart';
import 'Interface_Employés.dart';
import 'test_ID.dart'; // Import pour la page test biométrique

void main() {
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Gestion de Présence',
      theme: ThemeData(
        primarySwatch: Colors.blue,
      ),
      home: HomeSelectionPage(),
    );
  }
}

class HomeSelectionPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sélection Interface'),
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => AdminApp()), // Interface Admin
                );
              },
              child: Text('Interface Admin'),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => EmployeApp()), // Interface Employé
                );
              },
              child: Text('Interface Employé'),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TestIDPage()), // Test biométrique
                );
              },
              child: Text('Tester l\'authentification biométrique'),
            ),
          ],
        ),
      ),
    );
  }
}
