import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Configuration API unifiée
class ApiConfig {
  static const String baseUrl = 'http://192.168.43.221:8000';
  static const Duration timeout = Duration(seconds: 30);
}

// Modèles unifiés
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
  final bool isActive;
  final bool isAdmin;
  final bool isPresent;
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
    this.isActive = true,
    this.isAdmin = false,
    this.isPresent = false,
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
      isActive: json['is_active'] ?? true,
      isAdmin: json['is_admin'] ?? false,
      isPresent: json['is_present'] ?? false,
      photoUrl: json['photo_url'],
      createdAt: json['created_at'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'nom': nom,
      'prenom': prenom,
      'matricule': matricule,
      'poste': poste,
      'email': email,
      'telephone': telephone,
      'departement': departement,
      'salaire': salaire,
      'password': 'password123', // Mot de passe par défaut pour nouveaux employés
    };
  }
}

class AttendanceRecord {
  final String date;
  final int employeeId;
  final String employeeName;
  final String? heureArrivee;
  final String? heureDepart;
  final bool present;

  AttendanceRecord({
    required this.date,
    required this.employeeId,
    required this.employeeName,
    this.heureArrivee,
    this.heureDepart,
    required this.present,
  });

  DateTime get dateTime => DateTime.parse(date);

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      date: json['date'] ?? '',
      employeeId: json['employee_id'] ?? 0,
      employeeName: json['employee_name'] ?? '',
      heureArrivee: json['heure_arrivee'],
      heureDepart: json['heure_depart'],
      present: json['present'] ?? false,
    );
  }
}

class LoginResponse {
  final String accessToken;
  final String tokenType;
  final Employee userInfo;

  LoginResponse({
    required this.accessToken,
    required this.tokenType,
    required this.userInfo,
  });

  factory LoginResponse.fromJson(Map<String, dynamic> json) {
    return LoginResponse(
      accessToken: json['access_token'] ?? '',
      tokenType: json['token_type'] ?? 'bearer',
      userInfo: Employee.fromJson(json['user_info'] ?? {}),
    );
  }
}

// Exception personnalisée
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  ApiException(this.message, {this.statusCode});

  @override
  String toString() => 'ApiException: $message';
}

// Service API unifié
class UnifiedApiService {
  static String? _token;
  static Employee? _currentUser;
  static bool _isAdmin = false;

  // Getters
  static String? get token => _token;
  static Employee? get currentUser => _currentUser;
  static bool get isLoggedIn => _token != null;
  static bool get isAdmin => _isAdmin;

  // Headers pour les requêtes
  static Map<String, String> get _headers => {
    'Content-Type': 'application/json',
    if (_token != null) 'Authorization': 'Bearer $_token',
  };

  // Connexion unifiée
  static Future<LoginResponse> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final loginResponse = LoginResponse.fromJson(data);

        // Sauvegarder les informations
        _token = loginResponse.accessToken;
        _currentUser = loginResponse.userInfo;
        _isAdmin = loginResponse.userInfo.isAdmin;

        // Sauvegarder dans les préférences
        await _saveCredentials(loginResponse.accessToken, email);

        return loginResponse;
      } else {
        final error = jsonDecode(response.body);
        throw ApiException(
          error['detail'] ?? 'Erreur de connexion',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Erreur de connexion: ${e.toString()}');
    }
  }

  // Sauvegarder les identifiants
  static Future<void> _saveCredentials(String token, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('auth_token', token);
    await prefs.setString('user_email', email);
    await prefs.setBool('is_admin', _isAdmin);
  }

  // Charger les identifiants sauvegardés
  static Future<bool> loadSavedCredentials() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('auth_token');

      if (token != null) {
        _token = token;
        _isAdmin = prefs.getBool('is_admin') ?? false;

        try {
          _currentUser = await getCurrentEmployee();
          return true;
        } catch (e) {
          await logout();
          return false;
        }
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  // Déconnexion
  static Future<void> logout() async {
    _token = null;
    _currentUser = null;
    _isAdmin = false;

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }

  // Récupérer l'employé actuel
  static Future<Employee> getCurrentEmployee() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/employees/me'),
      headers: _headers,
    ).timeout(ApiConfig.timeout);

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      final employee = Employee.fromJson(data);
      _currentUser = employee;
      return employee;
    } else {
      throw ApiException(
        'Impossible de récupérer les informations utilisateur',
        statusCode: response.statusCode,
      );
    }
  }

  // ADMIN: Liste des employés
  static Future<List<Employee>> getEmployees() async {
    final response = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/employees/'),
      headers: _headers,
    ).timeout(ApiConfig.timeout);

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Employee.fromJson(json)).toList();
    } else {
      throw ApiException(
        'Erreur lors de la récupération des employés',
        statusCode: response.statusCode,
      );
    }
  }

  // ADMIN: Créer un employé
  static Future<bool> createEmployee(Employee employee) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/employees/'),
        headers: _headers,
        body: jsonEncode(employee.toJson()),
      ).timeout(ApiConfig.timeout);

      return response.statusCode == 200;
    } catch (e) {
      throw ApiException('Erreur lors de la création: ${e.toString()}');
    }
  }

  // ADMIN: Supprimer un employé
  static Future<bool> deleteEmployee(int employeeId) async {
    try {
      final response = await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/employees/$employeeId'),
        headers: _headers,
      ).timeout(ApiConfig.timeout);

      return response.statusCode == 200;
    } catch (e) {
      throw ApiException('Erreur lors de la suppression: ${e.toString()}');
    }
  }

  // EMPLOYEE: Pointage
  static Future<Map<String, dynamic>> recordAttendance(double latitude, double longitude) async {
    try {
      final response = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/attendance/check'),
        headers: _headers,
        body: jsonEncode({
          'latitude': latitude,
          'longitude': longitude,
          'timestamp': DateTime.now().toIso8601String(),
        }),
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        final error = jsonDecode(response.body);
        throw ApiException(
          error['detail'] ?? 'Erreur lors du pointage',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Erreur lors du pointage: ${e.toString()}');
    }
  }

  // EMPLOYEE: Historique des pointages
  static Future<List<AttendanceRecord>> getAttendanceHistory(int employeeId) async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/reports/employee/$employeeId'),
        headers: _headers,
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => AttendanceRecord.fromJson(json)).toList();
      } else {
        throw ApiException(
          'Erreur lors de la récupération de l\'historique',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Erreur historique: ${e.toString()}');
    }
  }

  // ADMIN: Rapports de présence
  static Future<List<AttendanceRecord>> getAttendanceReports({String? date}) async {
    try {
      String endpoint = '${ApiConfig.baseUrl}/reports/attendance';
      if (date != null) {
        endpoint += '?date=$date';
      }

      final response = await http.get(
        Uri.parse(endpoint),
        headers: _headers,
      ).timeout(ApiConfig.timeout);

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        return data.map((json) => AttendanceRecord.fromJson(json)).toList();
      } else {
        throw ApiException(
          'Erreur lors de la récupération des rapports',
          statusCode: response.statusCode,
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      throw ApiException('Erreur rapports: ${e.toString()}');
    }
  }

  // Test de connexion
  static Future<bool> testConnection() async {
    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/'),
      ).timeout(ApiConfig.timeout);

      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // Gestion des erreurs
  static String getErrorMessage(dynamic error) {
    if (error is ApiException) {
      return error.message;
    } else if (error.toString().contains('TimeoutException')) {
      return 'Délai d\'attente dépassé. Vérifiez votre connexion.';
    } else if (error.toString().contains('SocketException')) {
      return 'Impossible de se connecter au serveur.';
    } else {
      return 'Une erreur inattendue s\'est produite.';
    }
  }

  // Statistiques pour le dashboard
  static Future<Map<String, int>> getDashboardStats() async {
    try {
      final employees = await getEmployees();
      final present = employees.where((e) => e.isPresent).length;
      final absent = employees.length - present;

      return {
        'total': employees.length,
        'present': present,
        'absent': absent,
        'rate': employees.isEmpty ? 0 : ((present / employees.length) * 100).round(),
      };
    } catch (e) {
      return {
        'total': 0,
        'present': 0,
        'absent': 0,
        'rate': 0,
      };
    }
  }
}
