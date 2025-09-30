import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'dart:convert';

// Configuration API
class ApiConfig {
  static const String baseUrl = 'http://192.168.43.221:8000';
  static const Duration timeout = Duration(seconds: 30);
}

// Modèles
class Employee {
  final int id;
  final String nom;
  final String prenom;
  final String matricule;
  final String poste;
  final String email;
  final String? telephone;
  final String departement;
  final double salaire;
  final int soldeConges;
  final bool isActive;
  final bool isAdmin;
  final bool isPresent;
  final bool hasPointedToday;
  final bool hasPointedArrival;
  final bool hasPointedDeparture;
  final String? photoUrl;
  final String createdAt;

  Employee({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.matricule,
    required this.poste,
    required this.email,
    this.telephone,
    required this.departement,
    required this.salaire,
    this.soldeConges = 30,
    this.isActive = true,
    this.isAdmin = false,
    this.isPresent = false,
    this.hasPointedToday = false,
    this.hasPointedArrival = false,
    this.hasPointedDeparture = false,
    this.photoUrl,
    required this.createdAt,
  });

  String get nomComplet => '$prenom $nom';
  String get initiales => '${prenom.isNotEmpty ? prenom[0] : ''}${nom.isNotEmpty ? nom[0] : ''}';

  factory Employee.fromJson(Map<String, dynamic> json) {
    return Employee(
      id: json['id'] ?? 0,
      nom: json['nom'] ?? '',
      prenom: json['prenom'] ?? '',
      matricule: json['matricule'] ?? '',
      poste: json['poste'] ?? '',
      email: json['email'] ?? '',
      telephone: json['telephone'],
      departement: json['departement'] ?? '',
      salaire: (json['salaire'] ?? 0).toDouble(),
      soldeConges: json['solde_conges'] ?? 30,
      isActive: json['is_active'] ?? true,
      isAdmin: json['is_admin'] ?? false,
      isPresent: json['is_present'] ?? false,
      hasPointedToday: json['has_pointed_today'] ?? false,
      hasPointedArrival: json['hasPointedArrival'] ?? false,
      hasPointedDeparture: json['hasPointedDeparture'] ?? false,
      photoUrl: json['photo_url'],
      createdAt: json['created_at'] ?? '',
    );
  }
}

class LeaveRequest {
  final int? id;
  final int employeeId;
  final String typeConge;
  final String dateDebut;
  final String dateFin;
  final int nombreJours;
  final String? motif;
  final String statut;
  final String? commentaireAdmin;
  final String? employeeName;
  final String createdAt;

  LeaveRequest({
    this.id,
    required this.employeeId,
    required this.typeConge,
    required this.dateDebut,
    required this.dateFin,
    required this.nombreJours,
    this.motif,
    this.statut = 'en_attente',
    this.commentaireAdmin,
    this.employeeName,
    required this.createdAt,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'],
      employeeId: json['employee_id'],
      typeConge: json['type_conge'],
      dateDebut: json['date_debut'],
      dateFin: json['date_fin'],
      nombreJours: json['nombre_jours'],
      motif: json['motif'],
      statut: json['statut'] ?? 'en_attente',
      commentaireAdmin: json['commentaire_admin'],
      employeeName: json['employee_name'],
      createdAt: json['created_at'],
    );
  }
}

// Service API
class ApiService {
  static String? _token;
  static Employee? _currentUser;

  static String? get token => _token;
  static Employee? get currentUser => _currentUser;

  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  static Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _token = data['access_token'];
        _currentUser = Employee.fromJson(data['user_info']);
        await _saveCredentials(_token!, email);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> _saveCredentials(String token, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_email', email);
  }

  static Future<bool> loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');
      if (token != null) {
        _token = token;
        _currentUser = await getCurrentEmployee();
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<void> logout() async {
    _token = null;
    _currentUser = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
  }

  static Future<Employee> getCurrentEmployee() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/employees/me'),
      headers: _headers,
    ).timeout(ApiConfig.timeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _currentUser = Employee.fromJson(data);
      return _currentUser!;
    }
    throw Exception('Erreur');
  }

  static Future<Map<String, dynamic>> recordAttendance(double latitude, double longitude, String action) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/attendance/check'),
        headers: _headers,
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'timestamp': DateTime.now().toIso8601String(),
          'biometric_verified': true,
          'action': action,
        }),
      ).timeout(ApiConfig.timeout);

      print('📥 Status code: ${response.statusCode}');
      print('📥 Body: ${response.body}');

      // ✅ AJOUT : Vérifier le code de statut HTTP
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        // Le serveur a retourné une erreur
        try {
          final errorData = jsonDecode(response.body);
          return {
            'success': false,
            'message': errorData['detail'] ?? 'Erreur serveur',
          };
        } catch (e) {
          return {
            'success': false,
            'message': 'Erreur HTTP ${response.statusCode}',
          };
        }
      }
    } catch (e) {
      print('❌ Exception: $e');
      return {
        'success': false,
        'message': 'Erreur réseau: ${e.toString()}',
      };
    }
  }

  static Future<LeaveRequest> createLeaveRequest({
    required int employeeId,
    required String typeConge,
    required String dateDebut,
    required String dateFin,
    String? motif,
  }) async {
    final response = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/leaves/request'),
      headers: _headers,
      body: jsonEncode({
        'employee_id': employeeId,
        'type_conge': typeConge,
        'date_debut': dateDebut,
        'date_fin': dateFin,
        'motif': motif,
      }),
    ).timeout(ApiConfig.timeout);

    if (response.statusCode == 200) {
      return LeaveRequest.fromJson(jsonDecode(response.body));
    }
    throw Exception(jsonDecode(response.body)['detail'] ?? 'Erreur');
  }

  static Future<List<LeaveRequest>> getMyLeaveRequests() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/leaves/my-requests'),
      headers: _headers,
    ).timeout(ApiConfig.timeout);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => LeaveRequest.fromJson(json)).toList();
    }
    return [];
  }
}

// Écran de connexion
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final LocalAuthentication _localAuth = LocalAuthentication();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _biometricEnabled = false;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..forward();
    _checkBiometric();
  }

  @override
  void dispose() {
    _animationController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometric() async {
    try {
      final available = await _localAuth.canCheckBiometrics;
      setState(() => _biometricEnabled = available);
    } catch (e) {}
  }

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showMessage('Veuillez remplir tous les champs', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final success = await ApiService.login(_emailController.text.trim(), _passwordController.text);
    setState(() => _isLoading = false);

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const EmployeeHomeScreen()),
      );
    } else {
      _showMessage('Identifiants incorrects', isError: true);
    }
  }

  Future<void> _biometricLogin() async {
    try {
      final authenticated = await _localAuth.authenticate(
        localizedReason: 'Authentifiez-vous pour accéder',
        options: const AuthenticationOptions(biometricOnly: true),
      );

      if (authenticated) {
        final success = await ApiService.loadSavedCredentials();
        if (success) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (context) => const EmployeeHomeScreen()),
          );
        }
      }
    } catch (e) {}
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.indigo.shade700, Colors.indigo.shade900],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: FadeTransition(
                opacity: _animationController,
                child: Column(
                  children: [
                    Container(
                      width: 100,
                      height: 100,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.2),
                            blurRadius: 20,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: Icon(Icons.fingerprint, size: 50, color: Colors.indigo.shade700),
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'CENADI',
                      style: TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 2,
                      ),
                    ),
                    const Text(
                      'Gestion de Présence & Congés',
                      style: TextStyle(fontSize: 16, color: Colors.white70),
                    ),
                    const SizedBox(height: 48),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          TextField(
                            controller: _emailController,
                            decoration: InputDecoration(
                              labelText: 'Email',
                              prefixIcon: const Icon(Icons.email_outlined),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _passwordController,
                            obscureText: _obscurePassword,
                            decoration: InputDecoration(
                              labelText: 'Mot de passe',
                              prefixIcon: const Icon(Icons.lock_outline),
                              suffixIcon: IconButton(
                                icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                                onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),
                          SizedBox(
                            width: double.infinity,
                            height: 50,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _login,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.indigo,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: _isLoading
                                  ? const CircularProgressIndicator(color: Colors.white)
                                  : const Text('Connexion', style: TextStyle(fontSize: 16, color: Colors.white)),
                            ),
                          ),
                          if (_biometricEnabled) ...[
                            const SizedBox(height: 16),
                            const Row(
                              children: [
                                Expanded(child: Divider()),
                                Padding(
                                  padding: EdgeInsets.symmetric(horizontal: 16),
                                  child: Text('ou'),
                                ),
                                Expanded(child: Divider()),
                              ],
                            ),
                            const SizedBox(height: 16),
                            OutlinedButton.icon(
                              onPressed: _biometricLogin,
                              icon: const Icon(Icons.fingerprint),
                              label: const Text('Biométrie'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 50),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// Écran principal
class EmployeeHomeScreen extends StatefulWidget {
  const EmployeeHomeScreen({super.key});

  @override
  State<EmployeeHomeScreen> createState() => _EmployeeHomeScreenState();
}

class _EmployeeHomeScreenState extends State<EmployeeHomeScreen> {
  int _currentIndex = 0;
  Employee? _currentEmployee;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEmployee();
  }

  Future<void> _loadEmployee() async {
    try {
      final emp = await ApiService.getCurrentEmployee();
      setState(() {
        _currentEmployee = emp;
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: [
          DashboardTab(employee: _currentEmployee!),
          AttendanceTab(employee: _currentEmployee!, onPointageSuccess: _loadEmployee),
          LeavesTab(employee: _currentEmployee!),
          ProfileTab(employee: _currentEmployee!),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _currentIndex,
        onDestinationSelected: (index) => setState(() => _currentIndex = index),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard), label: 'Accueil'),
          NavigationDestination(icon: Icon(Icons.fingerprint), label: 'Pointer'),
          NavigationDestination(icon: Icon(Icons.beach_access), label: 'Congés'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profil'),
        ],
      ),
    );
  }
}

// Onglet Pointage avec Arrivée ET Départ
class AttendanceTab extends StatefulWidget {
  final Employee employee;
  final VoidCallback onPointageSuccess;

  const AttendanceTab({super.key, required this.employee, required this.onPointageSuccess});

  @override
  State<AttendanceTab> createState() => _AttendanceTabState();
}
class _AttendanceTabState extends State<AttendanceTab> with SingleTickerProviderStateMixin {
  bool _isPointing = false;
  Position? _currentPosition;
  late AnimationController _pulseController;
  final LocalAuthentication _localAuth = LocalAuthentication();
  bool _isLoadingLocation = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    setState(() => _isLoadingLocation = true);
    try {
      // 🔹 Vérifier si le service de localisation est activé
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _showMessage('Veuillez activer le GPS', isError: true);
        setState(() => _isLoadingLocation = false);
        return;
      }

      // 🔹 Vérifier et demander les permissions
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          _showMessage('Permission GPS refusée', isError: true);
          setState(() => _isLoadingLocation = false);
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        _showMessage('Permission GPS refusée définitivement. Activez-la dans les paramètres', isError: true);
        setState(() => _isLoadingLocation = false);
        return;
      }

      // 🔹 Récupérer la position avec timeout
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentPosition = position;
        _isLoadingLocation = false;
      });

      print('✅ Position récupérée: ${position.latitude}, ${position.longitude}');

    } catch (e) {
      print('❌ Erreur GPS: $e');
      _showMessage('Erreur GPS: ${e.toString()}', isError: true);
      setState(() => _isLoadingLocation = false);
    }
  }

  Future<void> _performBiometricAttendance(String action) async {
    try {
      print('🔵 Début du pointage: $action');

      // 🔹 Vérifier si la position GPS est disponible
      if (_currentPosition == null) {
        _showMessage('Position GPS non disponible. Veuillez attendre ou actualiser.', isError: true);
        return;
      }

      // 🔹 Vérifier si la biométrie est disponible
      final canCheckBiometrics = await _localAuth.canCheckBiometrics;
      final isDeviceSupported = await _localAuth.isDeviceSupported();

      if (!canCheckBiometrics && !isDeviceSupported) {
        _showMessage('Authentification biométrique non disponible', isError: true);
        return;
      }

      // 🔹 Authentification biométrique
      bool authenticated = false;
      try {
        authenticated = await _localAuth.authenticate(
          localizedReason: action == 'arrival'
              ? 'Authentifiez-vous pour pointer votre arrivée'
              : 'Authentifiez-vous pour pointer votre départ',
          options: const AuthenticationOptions(
            biometricOnly: false, // 🔹 Permet le code PIN en fallback
            stickyAuth: true,
          ),
        );
      } catch (authError) {
        print('❌ Erreur d\'authentification: $authError');
        _showMessage('Erreur d\'authentification: ${authError.toString()}', isError: true);
        return;
      }

      if (!authenticated) {
        print('⚠️ Authentification annulée');
        return;
      }

      print('✅ Authentification réussie');
      setState(() => _isPointing = true);

      // 🔹 Appel API avec gestion d'erreur détaillée
      print('📡 Envoi au serveur: lat=${_currentPosition!.latitude}, lon=${_currentPosition!.longitude}');

      final result = await ApiService.recordAttendance(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
        action,
      );

      print('📥 Réponse serveur: $result');

      if (result['success'] == true) {
        HapticFeedback.lightImpact();
        _showMessage(result['message'] ?? 'Pointage enregistré avec succès ✅');
        widget.onPointageSuccess();
      } else {
        HapticFeedback.heavyImpact();
        String errorMsg = result['message'] ?? 'Erreur inconnue';
        print('❌ Erreur serveur: $errorMsg');
        _showMessage(errorMsg, isError: true);
      }

    } catch (e, stackTrace) {
      print('❌ Erreur de pointage: $e');
      print('Stack trace: $stackTrace');

      String errorMessage = 'Erreur de pointage';

      // 🔹 Messages d'erreur plus précis
      if (e.toString().contains('SocketException') || e.toString().contains('NetworkException')) {
        errorMessage = 'Erreur réseau. Vérifiez votre connexion internet';
      } else if (e.toString().contains('TimeoutException')) {
        errorMessage = 'Le serveur ne répond pas. Réessayez';
      } else if (e.toString().contains('FormatException')) {
        errorMessage = 'Erreur de format de données';
      } else {
        errorMessage = 'Erreur: ${e.toString()}';
      }

      _showMessage(errorMessage, isError: true);

    } finally {
      setState(() => _isPointing = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 5 : 3),
        action: isError ? SnackBarAction(
          label: 'OK',
          textColor: Colors.white,
          onPressed: () {},
        ) : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.indigo.shade50, Colors.white],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(24),
                child: Card(
                  elevation: 4,
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        StreamBuilder(
                          stream: Stream.periodic(const Duration(seconds: 1)),
                          builder: (context, snapshot) {
                            return Text(
                              DateFormat('HH:mm:ss').format(DateTime.now()),
                              style: TextStyle(
                                fontSize: 48,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo.shade700,
                              ),
                            );
                          },
                        ),
                        Text(
                          DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now()),
                          style: const TextStyle(fontSize: 16, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: _currentPosition != null ? Colors.green.shade50 : Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _currentPosition != null ? Colors.green.shade200 : Colors.orange.shade200,
                    ),
                  ),
                  child: Row(
                    children: [
                      _isLoadingLocation
                          ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : Icon(
                        _currentPosition != null ? Icons.location_on : Icons.location_off,
                        color: _currentPosition != null ? Colors.green : Colors.orange,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          _isLoadingLocation
                              ? 'Localisation en cours...'
                              : _currentPosition != null
                              ? 'Position GPS détectée ✓'
                              : 'Position GPS non disponible',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _currentPosition != null ? Colors.green.shade700 : Colors.orange.shade700,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _isLoadingLocation ? null : _getCurrentLocation,
                        icon: const Icon(Icons.refresh),
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              if (widget.employee.hasPointedArrival && widget.employee.hasPointedDeparture)
                Column(
                  children: [
                    Icon(Icons.check_circle, size: 80, color: Colors.green.shade400),
                    const SizedBox(height: 16),
                    Text(
                      'Journée complète',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Arrivée et départ enregistrés',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildPointageButton(
                      'ARRIVÉE',
                      Icons.login,
                      Colors.green,
                      'arrival',
                      widget.employee.hasPointedArrival,
                    ),
                    _buildPointageButton(
                      'DÉPART',
                      Icons.logout,
                      Colors.orange,
                      'departure',
                      widget.employee.hasPointedDeparture || !widget.employee.hasPointedArrival,
                    ),
                  ],
                ),
              const Spacer(),
              Padding(
                padding: const EdgeInsets.all(24),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.blue),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Pointez votre arrivée en début de journée et votre départ en fin de journée',
                          style: TextStyle(color: Colors.blue),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPointageButton(
      String label,
      IconData icon,
      Color color,
      String action,
      bool isDisabled,
      ) {
    return GestureDetector(
      onTap: isDisabled || _isPointing ? null : () => _performBiometricAttendance(action),
      child: AnimatedBuilder(
        animation: _pulseController,
        builder: (context, child) {
          return Transform.scale(
            scale: _isPointing || isDisabled ? 1.0 : 0.9 + (_pulseController.value * 0.1),
            child: Opacity(
              opacity: isDisabled ? 0.4 : 1.0,
              child: Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                  boxShadow: isDisabled
                      ? []
                      : [
                    BoxShadow(
                      color: color.withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: _isPointing
                    ? const Center(
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 3,
                  ),
                )
                    : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(icon, color: Colors.white, size: 50),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
// Onglet Dashboard
class DashboardTab extends StatelessWidget {
  final Employee employee;

  const DashboardTab({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          expandedHeight: 200,
          pinned: true,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo.shade600, Colors.indigo.shade800],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            child: Text(
                              employee.initiales,
                              style: TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.indigo.shade700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Bonjour, ${employee.prenom}!',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  employee.poste,
                                  style: const TextStyle(color: Colors.white70),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.all(16),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              // Statut du jour
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Statut du jour',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Icon(
                            employee.hasPointedArrival ? Icons.check_circle : Icons.pending,
                            color: employee.hasPointedArrival ? Colors.green : Colors.orange,
                            size: 32,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  employee.hasPointedArrival
                                      ? 'Arrivée enregistrée ✓'
                                      : 'En attente d\'arrivée',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now()),
                                  style: const TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (employee.hasPointedArrival) ...[
                        const SizedBox(height: 12),
                        const Divider(),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Icon(
                              employee.hasPointedDeparture ? Icons.check_circle : Icons.pending,
                              color: employee.hasPointedDeparture ? Colors.green : Colors.grey,
                              size: 32,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    employee.hasPointedDeparture
                                        ? 'Départ enregistré ✓'
                                        : 'En attente de départ',
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              // Solde congés
              Card(
                color: Colors.blue.shade50,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.blue.shade100,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.beach_access, color: Colors.blue, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Solde de congés', style: TextStyle(fontSize: 16)),
                            Text(
                              '${employee.soldeConges} jours restants',
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Actions rapides',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              if (!employee.hasPointedArrival || !employee.hasPointedDeparture)
                Card(
                  child: ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.indigo.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.fingerprint, color: Colors.indigo),
                    ),
                    title: Text(
                      !employee.hasPointedArrival ? 'Pointer l\'arrivée' : 'Pointer le départ',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      !employee.hasPointedArrival
                          ? 'Enregistrez votre présence'
                          : 'Terminez votre journée',
                    ),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  ),
                ),
            ]),
          ),
        ),
      ],
    );
  }
}

// Onglet Congés
class LeavesTab extends StatefulWidget {
  final Employee employee;

  const LeavesTab({super.key, required this.employee});

  @override
  State<LeavesTab> createState() => _LeavesTabState();
}

class _LeavesTabState extends State<LeavesTab> {
  List<LeaveRequest> _leaves = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLeaves();
  }

  Future<void> _loadLeaves() async {
    setState(() => _isLoading = true);
    final leaves = await ApiService.getMyLeaveRequests();
    setState(() {
      _leaves = leaves;
      _isLoading = false;
    });
  }

  void _showLeaveRequestDialog() {
    final formKey = GlobalKey<FormState>();
    String typeConge = 'annuel';
    DateTime? dateDebut;
    DateTime? dateFin;
    final motifController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Demande de congé'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    value: typeConge,
                    decoration: const InputDecoration(
                      labelText: 'Type de congé',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'annuel', child: Text('Congé annuel')),
                      DropdownMenuItem(value: 'maladie', child: Text('Congé maladie')),
                      DropdownMenuItem(value: 'sans_solde', child: Text('Sans solde')),
                    ],
                    onChanged: (value) => setDialogState(() => typeConge = value!),
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: Text(dateDebut == null
                        ? 'Date de début'
                        : DateFormat('dd/MM/yyyy').format(dateDebut!)),
                    trailing: const Icon(Icons.calendar_today),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey.shade400),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setDialogState(() => dateDebut = date);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  ListTile(
                    title: Text(dateFin == null
                        ? 'Date de fin'
                        : DateFormat('dd/MM/yyyy').format(dateFin!)),
                    trailing: const Icon(Icons.calendar_today),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: Colors.grey.shade400),
                    ),
                    onTap: () async {
                      final date = await showDatePicker(
                        context: context,
                        initialDate: dateDebut ?? DateTime.now(),
                        firstDate: dateDebut ?? DateTime.now(),
                        lastDate: DateTime.now().add(const Duration(days: 365)),
                      );
                      if (date != null) {
                        setDialogState(() => dateFin = date);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: motifController,
                    decoration: const InputDecoration(
                      labelText: 'Motif (optionnel)',
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 3,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (dateDebut == null || dateFin == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Veuillez sélectionner les dates')),
                  );
                  return;
                }

                try {
                  await ApiService.createLeaveRequest(
                    employeeId: widget.employee.id,
                    typeConge: typeConge,
                    dateDebut: DateFormat('yyyy-MM-dd').format(dateDebut!),
                    dateFin: DateFormat('yyyy-MM-dd').format(dateFin!),
                    motif: motifController.text.isEmpty ? null : motifController.text,
                  );

                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Demande envoyée avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  _loadLeaves();
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(e.toString()), backgroundColor: Colors.red),
                  );
                }
              },
              child: const Text('Envoyer'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes congés'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        onRefresh: _loadLeaves,
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Colors.blue.shade50,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.beach_access, color: Colors.blue),
                  const SizedBox(width: 8),
                  Text(
                    'Solde: ${widget.employee.soldeConges} jours',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _leaves.isEmpty
                  ? const Center(child: Text('Aucune demande'))
                  : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _leaves.length,
                itemBuilder: (context, index) {
                  final leave = _leaves[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _getStatusColor(leave.statut).withOpacity(0.2),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _getStatusIcon(leave.statut),
                          color: _getStatusColor(leave.statut),
                        ),
                      ),
                      title: Text('${_getTypeLabel(leave.typeConge)} - ${leave.nombreJours} jours'),
                      subtitle: Text(
                        '${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateDebut))} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateFin))}\n${_getStatusText(leave.statut)}',
                      ),
                      isThreeLine: true,
                      trailing: leave.commentaireAdmin != null
                          ? IconButton(
                        icon: const Icon(Icons.info_outline),
                        onPressed: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: const Text('Commentaire admin'),
                              content: Text(leave.commentaireAdmin!),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('OK'),
                                ),
                              ],
                            ),
                          );
                        },
                      )
                          : null,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showLeaveRequestDialog,
        icon: const Icon(Icons.add),
        label: const Text('Nouvelle demande'),
        backgroundColor: Colors.indigo,
      ),
    );
  }

  Color _getStatusColor(String statut) {
    switch (statut) {
      case 'approuve': return Colors.green;
      case 'refuse': return Colors.red;
      default: return Colors.orange;
    }
  }

  IconData _getStatusIcon(String statut) {
    switch (statut) {
      case 'approuve': return Icons.check_circle;
      case 'refuse': return Icons.cancel;
      default: return Icons.pending;
    }
  }

  String _getStatusText(String statut) {
    switch (statut) {
      case 'approuve': return 'Approuvé';
      case 'refuse': return 'Refusé';
      default: return 'En attente';
    }
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'annuel': return 'Congé annuel';
      case 'maladie': return 'Congé maladie';
      case 'sans_solde': return 'Sans solde';
      default: return 'Autre';
    }
  }
}

// Onglet Profil
class ProfileTab extends StatelessWidget {
  final Employee employee;

  const ProfileTab({super.key, required this.employee});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Déconnexion'),
                  content: const Text('Voulez-vous vous déconnecter ?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Annuler'),
                    ),
                    ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      child: const Text('Déconnexion'),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                await ApiService.logout();
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                      (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo.shade600, Colors.indigo.shade800],
                ),
              ),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: Colors.white,
                    child: Text(
                      employee.initiales,
                      style: TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: Colors.indigo.shade700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    employee.nomComplet,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    employee.poste,
                    style: const TextStyle(color: Colors.white70, fontSize: 16),
                  ),
                  Text(
                    employee.matricule,
                    style: const TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildInfoCard('Informations personnelles', [
                    _buildInfoRow(Icons.email, 'Email', employee.email),
                    _buildInfoRow(Icons.phone, 'Téléphone', employee.telephone ?? 'Non renseigné'),
                    _buildInfoRow(Icons.business, 'Département', employee.departement),
                  ]),
                  const SizedBox(height: 16),
                  _buildInfoCard('Congés', [
                    _buildInfoRow(Icons.beach_access, 'Solde', '${employee.soldeConges} jours'),
                  ]),
                  const SizedBox(height: 16),
                  _buildInfoCard('Statut', [
                    _buildInfoRow(
                      employee.hasPointedArrival ? Icons.check_circle : Icons.cancel,
                      'Arrivée',
                      employee.hasPointedArrival ? 'Pointée' : 'Non pointée',
                    ),
                    _buildInfoRow(
                      employee.hasPointedDeparture ? Icons.check_circle : Icons.cancel,
                      'Départ',
                      employee.hasPointedDeparture ? 'Pointé' : 'Non pointé',
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
          ),
          const Divider(height: 1),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: Colors.indigo),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}