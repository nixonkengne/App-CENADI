import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';

void main() {
  runApp(const EmployeApp());
}

class EmployeApp extends StatelessWidget {
  const EmployeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Gestion Présence CENADI',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const HomePage(),
    );
  }
}

class AttendanceRecord {
  final String? arrivalTime;
  final String? arrivalDate;
  final String? departureTime;
  final String? departureDate;

  AttendanceRecord({
    this.arrivalTime,
    this.arrivalDate,
    this.departureTime,
    this.departureDate,
  });

  bool get hasArrived => arrivalTime != null;
  bool get hasDeparted => departureTime != null;

  String get workDuration {
    if (!hasArrived || !hasDeparted) return "En cours...";

    try {
      final arrival = DateFormat('HH:mm:ss').parse(arrivalTime!);
      final departure = DateFormat('HH:mm:ss').parse(departureTime!);
      final duration = departure.difference(arrival);

      final hours = duration.inHours;
      final minutes = duration.inMinutes % 60;
      return "${hours}h ${minutes}min";
    } catch (e) {
      return "Calcul impossible";
    }
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  AttendanceRecord _record = AttendanceRecord();
  bool _isAuthenticating = false;

  final LocalAuthentication _localAuth = LocalAuthentication();
  late AnimationController _buttonController;
  late AnimationController _cardController;

  @override
  void initState() {
    super.initState();
    _buttonController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _cardController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _buttonController.dispose();
    _cardController.dispose();
    super.dispose();
  }

  Future<bool> _authenticateUser() async {
    try {
      setState(() => _isAuthenticating = true);

      final bool isAvailable = await _localAuth.canCheckBiometrics;
      final bool isSupported = await _localAuth.isDeviceSupported();

      if (!isAvailable || !isSupported) {
        _showMessage("Authentification biométrique non disponible", isError: true);
        return false;
      }

      final availableBiometrics = await _localAuth.getAvailableBiometrics();
      if (availableBiometrics.isEmpty) {
        _showMessage("Configurez d'abord votre biométrie", isError: true);
        return false;
      }

      return await _localAuth.authenticate(
        localizedReason: _record.hasArrived
            ? 'Confirmez votre départ'
            : 'Confirmez votre arrivée',
        options: const AuthenticationOptions(
          biometricOnly: true,
          stickyAuth: true,
        ),
      );

    } on PlatformException catch (e) {
      _handleAuthError(e.code);
      return false;
    } catch (e) {
      _showMessage("Erreur d'authentification", isError: true);
      return false;
    } finally {
      if (mounted) setState(() => _isAuthenticating = false);
    }
  }

  void _handleAuthError(String code) {
    final messages = {
      'NotAvailable': 'Biométrie non disponible',
      'NotEnrolled': 'Aucune biométrie enregistrée',
      'LockedOut': 'Trop de tentatives. Réessayez plus tard',
      'PermanentlyLockedOut': 'Biométrie désactivée',
    };
    _showMessage(messages[code] ?? 'Erreur d\'authentification', isError: true);
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error : Icons.check_circle,
              color: Colors.white,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleAttendance() async {
    _buttonController.forward().then((_) => _buttonController.reverse());

    if (!await _authenticateUser()) return;

    setState(() {
      final now = DateTime.now();
      final time = DateFormat('HH:mm:ss').format(now);
      final date = DateFormat('dd/MM/yyyy').format(now);

      if (!_record.hasArrived) {
        _record = AttendanceRecord(
          arrivalTime: time,
          arrivalDate: date,
          departureTime: _record.departureTime,
          departureDate: _record.departureDate,
        );
        _showMessage('Arrivée enregistrée !');
      } else {
        _record = AttendanceRecord(
          arrivalTime: _record.arrivalTime,
          arrivalDate: _record.arrivalDate,
          departureTime: time,
          departureDate: date,
        );
        _showMessage('Départ enregistré !');
      }
    });

    _cardController.forward().then((_) => _cardController.reverse());
  }

  Widget _buildTimeCard(String title, String? time, String? date, Color color) {
    if (time == null) return const SizedBox.shrink();

    return AnimatedBuilder(
      animation: _cardController,
      builder: (context, child) {
        return Transform.scale(
          scale: 1.0 + (_cardController.value * 0.05),
          child: Card(
            elevation: 4,
            margin: const EdgeInsets.symmetric(vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: LinearGradient(
                  colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: color,
                    child: Icon(
                      title.contains('Arrivée') ? Icons.login : Icons.logout,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (date != null)
                          Text(
                            date,
                            style: TextStyle(color: Colors.grey[600], fontSize: 12),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isPresent = _record.hasArrived && !_record.hasDeparted;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Pointage CENADI"),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Carte employé
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: const LinearGradient(
                    colors: [Colors.blue, Colors.blueAccent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 25,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.person, color: Colors.blue, size: 30),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "KENGNE Nixon",
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            "EMP-001",
                            style: TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      Icons.fingerprint,
                      color: Colors.white70,
                      size: 24,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Statut actuel
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isPresent ? Colors.green.withOpacity(0.1) : Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isPresent ? Colors.green : Colors.orange,
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    isPresent ? Icons.circle : Icons.circle_outlined,
                    color: isPresent ? Colors.green : Colors.orange,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    isPresent ? "Présent" : "Absent",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: isPresent ? Colors.green : Colors.orange,
                    ),
                  ),
                  const Spacer(),
                  if (_record.hasArrived)
                    Text(
                      "Temps: ${_record.workDuration}",
                      style: const TextStyle(fontSize: 12),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // Cartes de pointage
            Expanded(
              child: Column(
                children: [
                  _buildTimeCard(
                    "Heure d'arrivée",
                    _record.arrivalTime,
                    _record.arrivalDate,
                    Colors.green,
                  ),
                  _buildTimeCard(
                    "Heure de départ",
                    _record.departureTime,
                    _record.departureDate,
                    Colors.orange,
                  ),
                ],
              ),
            ),

            // Bouton principal
            ScaleTransition(
              scale: Tween<double>(begin: 1.0, end: 0.95).animate(_buttonController),
              child: Container(
                width: double.infinity,
                height: 60,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(
                    colors: _record.hasArrived && !_record.hasDeparted
                        ? [Colors.red, Colors.redAccent]
                        : [Colors.green, Colors.greenAccent],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: (_record.hasArrived && !_record.hasDeparted ? Colors.red : Colors.green)
                          .withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: _isAuthenticating ? null : _handleAttendance,
                  child: _isAuthenticating
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        _record.hasArrived && !_record.hasDeparted
                            ? Icons.exit_to_app
                            : Icons.login,
                        color: Colors.white,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        _record.hasArrived && !_record.hasDeparted
                            ? "Pointer Départ"
                            : "Pointer Arrivée",
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Info sécurité
            const Text(
              "🔒 Authentification biométrique sécurisée",
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}