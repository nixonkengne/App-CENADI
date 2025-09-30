import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'dart:convert';
import 'dart:async';

// ============= MODÈLES =============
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
  bool isPresent;
  bool hasPointedToday;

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
    this.isPresent = false,
    this.hasPointedToday = false,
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
      isPresent: json['is_present'] ?? false,
      hasPointedToday: json['has_pointed_today'] ?? false,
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
      'password': 'password123',
    };
  }
}

class LeaveRequest {
  final int id;
  final int employeeId;
  final String employeeName;
  final String typeConge;
  final String dateDebut;
  final String dateFin;
  final int nombreJours;
  final String? motif;
  final String statut;
  final String? commentaireAdmin;
  final String createdAt;

  LeaveRequest({
    required this.id,
    required this.employeeId,
    required this.employeeName,
    required this.typeConge,
    required this.dateDebut,
    required this.dateFin,
    required this.nombreJours,
    this.motif,
    required this.statut,
    this.commentaireAdmin,
    required this.createdAt,
  });

  factory LeaveRequest.fromJson(Map<String, dynamic> json) {
    return LeaveRequest(
      id: json['id'] ?? 0,
      employeeId: json['employee_id'] ?? 0,
      employeeName: json['employee_name'] ?? '',
      typeConge: json['type_conge'] ?? '',
      dateDebut: json['date_debut'] ?? '',
      dateFin: json['date_fin'] ?? '',
      nombreJours: json['nombre_jours'] ?? 0,
      motif: json['motif'],
      statut: json['statut'] ?? 'en_attente',
      commentaireAdmin: json['commentaire_admin'],
      createdAt: json['created_at'] ?? '',
    );
  }

  Color get statusColor {
    switch (statut) {
      case 'approuve': return Colors.green;
      case 'refuse': return Colors.red;
      default: return Colors.orange;
    }
  }

  String get statusLabel {
    switch (statut) {
      case 'approuve': return 'Approuvé';
      case 'refuse': return 'Refusé';
      default: return 'En attente';
    }
  }

  String get typeLabel {
    switch (typeConge) {
      case 'annuel': return 'Congé annuel';
      case 'maladie': return 'Congé maladie';
      case 'sans_solde': return 'Sans solde';
      default: return 'Autre';
    }
  }
}

class ChatMessage {
  final String text;
  final bool isUser;
  final DateTime timestamp;
  final Map<String, dynamic>? data;

  ChatMessage({
    required this.text,
    required this.isUser,
    required this.timestamp,
    this.data,
  });
}

// ============= SERVICE API =============
class AdminApiService {
  static const String baseUrl = 'http://192.168.43.221:8000';
  static String? _token;
  static Future<Map<String, dynamic>> getEmployeeAttendance(int employeeId) async {
    final response = await http.get(
      Uri.parse('$baseUrl/employees/$employeeId/attendance'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }
    return {};
  }
  static Future<bool> login(String email, String password) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/auth/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        _token = data['access_token'];
        final userInfo = data['user_info'];
        if (userInfo == null || userInfo['is_admin'] != true) return false;

        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('admin_token', _token!);
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  static Future<List<Employee>> getEmployees() async {
    final response = await http.get(
      Uri.parse('$baseUrl/employees/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Employee.fromJson(json)).toList();
    }
    return [];
  }

  static Future<bool> createEmployee(Employee employee) async {
    final response = await http.post(
      Uri.parse('$baseUrl/employees/'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode(employee.toJson()),
    );
    return response.statusCode == 200;
  }

  static Future<bool> deleteEmployee(int id) async {
    final response = await http.delete(
      Uri.parse('$baseUrl/employees/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
    );
    return response.statusCode == 200;
  }

  static Future<Map<String, dynamic>> getDashboardStats() async {
    final response = await http.get(
      Uri.parse('$baseUrl/stats/dashboard'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {};
  }

  static Future<List<LeaveRequest>> getAllLeaves({String? statut}) async {
    String url = '$baseUrl/leaves/all';
    if (statut != null) url += '?statut=$statut';

    final response = await http.get(
      Uri.parse(url),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
    );
    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => LeaveRequest.fromJson(json)).toList();
    }
    return [];
  }

  static Future<bool> processLeaveRequest(int leaveId, String action, {String? commentaire}) async {
    final response = await http.put(
      Uri.parse('$baseUrl/leaves/$leaveId/action'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({'action': action, 'commentaire': commentaire}),
    );
    return response.statusCode == 200;
  }

  static Future<Map<String, dynamic>> askChatbot(String question, {int? employeeId}) async {
    final response = await http.post(
      Uri.parse('$baseUrl/admin/chatbot'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $_token',
      },
      body: jsonEncode({'question': question, 'employee_id': employeeId}),
    );
    if (response.statusCode == 200) return jsonDecode(response.body);
    return {'answer': 'Erreur de communication', 'data': null};
  }
}

// ============= ÉCRAN DE CONNEXION =============
class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  final _emailController = TextEditingController(text: 'admin@cenadi.com');
  final _passwordController = TextEditingController(text: 'admin123');
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _login() async {
    if (_emailController.text.isEmpty || _passwordController.text.isEmpty) {
      _showMessage('Veuillez remplir tous les champs', isError: true);
      return;
    }

    setState(() => _isLoading = true);
    final success = await AdminApiService.login(_emailController.text.trim(), _passwordController.text);
    setState(() => _isLoading = false);

    if (success) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const AdminDashboard()),
      );
    } else {
      _showMessage('Identifiants invalides ou accès non autorisé', isError: true);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: isError ? Colors.red : Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [Colors.indigo.shade600, Colors.indigo.shade800]),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Icon(Icons.admin_panel_settings, color: Colors.white, size: 40),
                  ),
                  const SizedBox(height: 24),
                  const Text('Administration CENADI', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: 400,
                    child: TextField(
                      controller: _emailController,
                      decoration: InputDecoration(
                        labelText: 'Email administrateur',
                        prefixIcon: const Icon(Icons.email_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: 400,
                    child: TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Mot de passe',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      onSubmitted: (_) => _login(),
                    ),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 400,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _login,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.indigo,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      ),
                      child: _isLoading
                          ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                          : const Text('Se connecter', style: TextStyle(fontSize: 16, color: Colors.white)),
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

// ============= DASHBOARD PRINCIPAL =============
class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedIndex = 0;
  final PageController _pageController = PageController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: PageView(
              controller: _pageController,
              onPageChanged: (index) => setState(() => _selectedIndex = index),
              children: const [
                DashboardTab(),
                EmployeesTab(),
                LeavesManagementTab(),
                ChatbotTab(),
                SettingsTab(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSidebar() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.indigo.shade800, Colors.indigo.shade900],
        ),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
                  child: Icon(Icons.business_center, color: Colors.indigo.shade700, size: 30),
                ),
                const SizedBox(height: 12),
                const Text('CENADI Admin', style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildNavItem(0, Icons.dashboard, 'Tableau de bord'),
                _buildNavItem(1, Icons.people, 'Employés'),
                _buildNavItem(2, Icons.beach_access, 'Congés'),
                _buildNavItem(3, Icons.chat, 'Assistant IA'),
                _buildNavItem(4, Icons.settings, 'Paramètres'),
                const SizedBox(height: 20),
                const Divider(color: Colors.white24),
                const SizedBox(height: 20),
                ListTile(
                  leading: const Icon(Icons.logout, color: Colors.white70),
                  title: const Text('Déconnexion', style: TextStyle(color: Colors.white70)),
                  onTap: () => _logout(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String title) {
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: isSelected ? Colors.white : Colors.white70),
        title: Text(title, style: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontWeight: isSelected ? FontWeight.bold : FontWeight.normal)),
        selected: isSelected,
        selectedTileColor: Colors.white.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onTap: () {
          setState(() => _selectedIndex = index);
          _pageController.animateToPage(index, duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
        },
      ),
    );
  }

  Future<void> _logout() async {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
          (route) => false,
    );
  }
}

// ============= ONGLET CHATBOT =============
class ChatbotTab extends StatefulWidget {
  const ChatbotTab({super.key});

  @override
  State<ChatbotTab> createState() => _ChatbotTabState();
}

class _ChatbotTabState extends State<ChatbotTab> {
  final List<ChatMessage> _messages = [];
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _addBotMessage('Bonjour! Je suis votre assistant IA. Je peux vous aider avec:\n• Statistiques générales\n• Informations sur un employé\n• État des demandes de congés\n\nPosez-moi une question!');
  }

  void _addBotMessage(String text, {Map<String, dynamic>? data}) {
    setState(() {
      _messages.add(ChatMessage(text: text, isUser: false, timestamp: DateTime.now(), data: data));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final userMessage = _messageController.text.trim();
    setState(() {
      _messages.add(ChatMessage(text: userMessage, isUser: true, timestamp: DateTime.now()));
      _isLoading = true;
    });
    _messageController.clear();
    _scrollToBottom();

    try {
      final response = await AdminApiService.askChatbot(userMessage);
      setState(() => _isLoading = false);
      _addBotMessage(response['answer'] ?? 'Erreur de réponse', data: response['data']);
    } catch (e) {
      setState(() => _isLoading = false);
      _addBotMessage('Erreur de communication avec le serveur');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(colors: [Colors.purple.shade400, Colors.purple.shade600]),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.smart_toy, color: Colors.white, size: 28),
              ),
              const SizedBox(width: 16),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Assistant IA CENADI', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                  Text('Votre assistant intelligent pour la gestion', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Card(
              child: Column(
                children: [
                  Expanded(
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (index == _messages.length && _isLoading) {
                          return _buildLoadingIndicator();
                        }
                        final message = _messages[index];
                        return _buildMessageBubble(message);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _messageController,
                            decoration: InputDecoration(
                              hintText: 'Posez votre question...',
                              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              filled: true,
                              fillColor: Colors.grey[100],
                            ),
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        const SizedBox(width: 12),
                        IconButton.filled(
                          onPressed: _sendMessage,
                          icon: const Icon(Icons.send),
                          style: IconButton.styleFrom(
                            backgroundColor: Colors.indigo,
                            foregroundColor: Colors.white,
                            minimumSize: const Size(48, 48),
                          ),
                        ),
                      ],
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

  Widget _buildMessageBubble(ChatMessage message) {
    return Align(
      alignment: message.isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: message.isUser ? Colors.indigo : Colors.grey[200],
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(color: message.isUser ? Colors.white : Colors.black87),
            ),
            const SizedBox(height: 4),
            Text(
              DateFormat('HH:mm').format(message.timestamp),
              style: TextStyle(
                fontSize: 10,
                color: message.isUser ? Colors.white70 : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator() {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Colors.grey[200], borderRadius: BorderRadius.circular(16)),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 12),
            Text('Réflexion en cours...'),
          ],
        ),
      ),
    );
  }
}

// ONGLET TABLEAU DE BORD ADMIN
class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  Map<String, dynamic> _stats = {};
  bool _isLoading = true;
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _loadData();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final stats = await AdminApiService.getDashboardStats();
    if (mounted) {
      setState(() {
        _stats = stats;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        physics: const AlwaysScrollableScrollPhysics(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Text('Tableau de Bord', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
                const Spacer(),
                Text(DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now()), style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(child: _buildStatCard('Total Employés', _stats['total_employees']?.toString() ?? '0', Icons.people, Colors.blue)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('Présents', _stats['present_today']?.toString() ?? '0', Icons.check_circle, Colors.green)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('Absents', _stats['absent_today']?.toString() ?? '0', Icons.cancel, Colors.red)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('Taux', '${_stats['attendance_rate']?.toString() ?? '0'}%', Icons.trending_up, Colors.orange)),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(child: _buildStatCard('Congés en attente', _stats['pending_leaves']?.toString() ?? '0', Icons.pending, Colors.orange)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('Approuvés ce mois', _stats['approved_leaves_month']?.toString() ?? '0', Icons.check, Colors.green)),
                const SizedBox(width: 16),
                Expanded(child: _buildStatCard('Total ce mois', _stats['total_leaves_month']?.toString() ?? '0', Icons.calendar_month, Colors.blue)),
                const SizedBox(width: 16),
                Expanded(child: Container()),
              ],
            ),
            const SizedBox(height: 32),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Présences des 7 derniers jours', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 24),
                    SizedBox(height: 250, child: _buildWeeklyChart()),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: color)),
            Text(title, style: const TextStyle(fontSize: 12), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildWeeklyChart() {
    final weeklyData = _stats['attendance_week'] as List<dynamic>? ?? [];

    if (weeklyData.isEmpty) {
      return const Center(child: Text('Aucune donnée disponible'));
    }

    final maxY = weeklyData.fold<double>(0, (max, item) =>
    (item['present'] as num).toDouble() > max ? (item['present'] as num).toDouble() : max
    );

    return BarChart(
      BarChartData(
        alignment: BarChartAlignment.spaceAround,
        maxY: maxY * 1.2,
        titlesData: FlTitlesData(
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                if (value.toInt() >= 0 && value.toInt() < weeklyData.length) {
                  final date = DateTime.parse(weeklyData[value.toInt()]['date']);
                  return Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      DateFormat('EEE', 'fr_FR').format(date),
                      style: const TextStyle(fontSize: 12),
                    ),
                  );
                }
                return const Text('');
              },
            ),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 40,
              getTitlesWidget: (value, meta) {
                return Text(value.toInt().toString());
              },
            ),
          ),
          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        ),
        borderData: FlBorderData(show: false),
        barGroups: weeklyData.asMap().entries.map((entry) {
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: (entry.value['present'] as num).toDouble(),
                color: Colors.indigo,
                width: 20,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(4)),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ONGLET EMPLOYÉS
class EmployeesTab extends StatefulWidget {
  const EmployeesTab({super.key});

  @override
  State<EmployeesTab> createState() => _EmployeesTabState();
}

class _EmployeesTabState extends State<EmployeesTab> {
  List<Employee> _employees = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadEmployees();
  }

  Future<void> _loadEmployees() async {
    setState(() => _isLoading = true);
    final employees = await AdminApiService.getEmployees();
    setState(() {
      _employees = employees;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            children: [
              const Text('Gestion des Employés', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _showAddEmployeeDialog(),
                icon: const Icon(Icons.add, color: Colors.white),
                label: const Text('Ajouter', style: TextStyle(color: Colors.white)),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _employees.isEmpty
                ? const Center(child: Text('Aucun employé'))
                : ListView.builder(
              itemCount: _employees.length,
              itemBuilder: (context, index) {
                final emp = _employees[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    // ✅ AJOUT DU CLIC POUR VOIR LES DÉTAILS
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => EmployeeDetailScreen(employee: emp),
                        ),
                      );
                    },
                    leading: CircleAvatar(
                      backgroundColor: emp.hasPointedToday ? Colors.green : Colors.grey,
                      child: Text(emp.initiales, style: const TextStyle(color: Colors.white)),
                    ),
                    title: Text(emp.nomComplet, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text('${emp.poste} - ${emp.departement}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: emp.hasPointedToday ? Colors.green.shade100 : Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            emp.hasPointedToday ? 'Présent' : 'Absent',
                            style: TextStyle(
                              fontSize: 12,
                              color: emp.hasPointedToday ? Colors.green.shade700 : Colors.grey.shade700,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _deleteEmployee(emp),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showAddEmployeeDialog() {
    final nomController = TextEditingController();
    final prenomController = TextEditingController();
    final matriculeController = TextEditingController();
    final posteController = TextEditingController();
    final emailController = TextEditingController();
    final telephoneController = TextEditingController();
    final departementController = TextEditingController();
    final salaireController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ajouter un employé'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nomController, decoration: const InputDecoration(labelText: 'Nom')),
              TextField(controller: prenomController, decoration: const InputDecoration(labelText: 'Prénom')),
              TextField(controller: matriculeController, decoration: const InputDecoration(labelText: 'Matricule')),
              TextField(controller: posteController, decoration: const InputDecoration(labelText: 'Poste')),
              TextField(controller: emailController, decoration: const InputDecoration(labelText: 'Email')),
              TextField(controller: telephoneController, decoration: const InputDecoration(labelText: 'Téléphone')),
              TextField(controller: departementController, decoration: const InputDecoration(labelText: 'Département')),
              TextField(controller: salaireController, decoration: const InputDecoration(labelText: 'Salaire'), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              final employee = Employee(
                id: 0,
                nom: nomController.text,
                prenom: prenomController.text,
                matricule: matriculeController.text,
                poste: posteController.text,
                email: emailController.text,
                telephone: telephoneController.text,
                departement: departementController.text,
                salaire: double.tryParse(salaireController.text) ?? 0,
              );

              final success = await AdminApiService.createEmployee(employee);
              Navigator.pop(context);

              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Employé ajouté'), backgroundColor: Colors.green),
                );
                _loadEmployees();
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Erreur lors de l\'ajout'), backgroundColor: Colors.red),
                );
              }
            },
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteEmployee(Employee emp) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment supprimer ${emp.nomComplet} ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final success = await AdminApiService.deleteEmployee(emp.id);
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Employé supprimé'), backgroundColor: Colors.green),
        );
        _loadEmployees();
      }
    }
  }
}

// ============= ÉCRAN DÉTAILS EMPLOYÉ =============
class EmployeeDetailScreen extends StatefulWidget {
  final Employee employee;

  const EmployeeDetailScreen({super.key, required this.employee});

  @override
  State<EmployeeDetailScreen> createState() => _EmployeeDetailScreenState();
}

class _EmployeeDetailScreenState extends State<EmployeeDetailScreen> {
  Map<String, dynamic> _data = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final data = await AdminApiService.getEmployeeAttendance(widget.employee.id);
    setState(() {
      _data = data;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: Text('Détails - ${widget.employee.nomComplet}'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildEmployeeCard(),
            const SizedBox(height: 24),
            _buildAttendanceHistory(),
          ],
        ),
      ),
    );
  }

  Widget _buildEmployeeCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Colors.indigo,
              child: Text(
                widget.employee.initiales,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              widget.employee.nomComplet,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            Text(
              widget.employee.poste,
              style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoColumn('Matricule', widget.employee.matricule),
                _buildInfoColumn('Département', widget.employee.departement),
                _buildInfoColumn('Congés', '${widget.employee.soldeConges} jours'),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildInfoColumn('Email', widget.employee.email),
                _buildInfoColumn('Téléphone', widget.employee.telephone ?? 'N/A'),
                _buildInfoColumn('Salaire', '${widget.employee.salaire.toStringAsFixed(0)} FCFA'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }

  Widget _buildAttendanceHistory() {
    final records = _data['attendance_records'] as List<dynamic>? ?? [];

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Historique de pointage (30 derniers jours)',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            if (records.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(32),
                  child: Text('Aucun pointage enregistré'),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: records.length,
                itemBuilder: (context, index) {
                  final record = records[index];
                  final date = DateTime.parse(record['date']);
                  final hasArrival = record['heure_arrivee'] != null;
                  final hasDeparture = record['heure_depart'] != null;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.grey[50],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey[200]!),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: hasArrival && hasDeparture
                                ? Colors.green[100]
                                : hasArrival
                                ? Colors.orange[100]
                                : Colors.red[100],
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            hasArrival && hasDeparture
                                ? Icons.check_circle
                                : hasArrival
                                ? Icons.schedule
                                : Icons.cancel,
                            color: hasArrival && hasDeparture
                                ? Colors.green[700]
                                : hasArrival
                                ? Colors.orange[700]
                                : Colors.red[700],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(date),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  if (hasArrival) ...[
                                    const Icon(Icons.login, size: 16, color: Colors.green),
                                    const SizedBox(width: 4),
                                    Text('Arrivée: ${record['heure_arrivee']}'),
                                    const SizedBox(width: 16),
                                  ],
                                  if (hasDeparture) ...[
                                    const Icon(Icons.logout, size: 16, color: Colors.red),
                                    const SizedBox(width: 4),
                                    Text('Départ: ${record['heure_depart']}'),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

// ONGLET GESTION DES CONGÉS
class LeavesManagementTab extends StatefulWidget {
  const LeavesManagementTab({super.key});

  @override
  State<LeavesManagementTab> createState() => _LeavesManagementTabState();
}

class _LeavesManagementTabState extends State<LeavesManagementTab> with SingleTickerProviderStateMixin {
  List<LeaveRequest> _allLeaves = [];
  List<LeaveRequest> _filteredLeaves = [];
  bool _isLoading = true;
  Timer? _refreshTimer;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(_onTabChanged);
    _loadLeaves();
    _startAutoRefresh();
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  void _startAutoRefresh() {
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _loadLeaves();
    });
  }

  void _onTabChanged() {
    _filterLeaves();
  }

  Future<void> _loadLeaves() async {
    final leaves = await AdminApiService.getAllLeaves();
    if (mounted) {
      setState(() {
        _allLeaves = leaves;
        _isLoading = false;
        _filterLeaves();
      });
    }
  }

  void _filterLeaves() {
    setState(() {
      switch (_tabController.index) {
        case 0:
          _filteredLeaves = _allLeaves.where((l) => l.statut == 'en_attente').toList();
          break;
        case 1:
          _filteredLeaves = _allLeaves.where((l) => l.statut == 'approuve').toList();
          break;
        case 2:
          _filteredLeaves = _allLeaves.where((l) => l.statut == 'refuse').toList();
          break;
      }
    });
  }

  Future<void> _processLeave(LeaveRequest leave, String action) async {
    final commentaireController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(action == 'approve' ? 'Approuver la demande' : 'Refuser la demande'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Employé: ${leave.employeeName}'),
            Text('Type: ${leave.typeLabel}'),
            Text('Période: ${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateDebut))} - ${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateFin))}'),
            Text('Durée: ${leave.nombreJours} jour(s)'),
            const SizedBox(height: 16),
            TextField(
              controller: commentaireController,
              decoration: const InputDecoration(
                labelText: 'Commentaire (optionnel)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: action == 'approve' ? Colors.green : Colors.red,
            ),
            child: Text(action == 'approve' ? 'Approuver' : 'Refuser'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      final success = await AdminApiService.processLeaveRequest(
        leave.id,
        action,
        commentaire: commentaireController.text.isEmpty ? null : commentaireController.text,
      );

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Demande ${action == 'approve' ? 'approuvée' : 'refusée'}'),
            backgroundColor: Colors.green,
          ),
        );
        _loadLeaves();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pendingCount = _allLeaves.where((l) => l.statut == 'en_attente').length;

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('Gestion des Congés', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const Spacer(),
              if (pendingCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '$pendingCount en attente',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 24),
          TabBar(
            controller: _tabController,
            labelColor: Colors.indigo,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.indigo,
            tabs: [
              Tab(text: 'En attente (${_allLeaves.where((l) => l.statut == 'en_attente').length})'),
              Tab(text: 'Approuvés (${_allLeaves.where((l) => l.statut == 'approuve').length})'),
              Tab(text: 'Refusés (${_allLeaves.where((l) => l.statut == 'refuse').length})'),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredLeaves.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.inbox, size: 64, color: Colors.grey.shade400),
                  const SizedBox(height: 16),
                  Text(
                    'Aucune demande',
                    style: TextStyle(fontSize: 18, color: Colors.grey.shade600),
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadLeaves,
              child: ListView.builder(
                itemCount: _filteredLeaves.length,
                itemBuilder: (context, index) {
                  final leave = _filteredLeaves[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                backgroundColor: leave.statusColor.withOpacity(0.2),
                                child: Text(
                                  leave.employeeName.split(' ').map((e) => e[0]).take(2).join(),
                                  style: TextStyle(
                                    color: leave.statusColor,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      leave.employeeName,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    Text(
                                      leave.typeLabel,
                                      style: TextStyle(color: Colors.grey.shade600),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: leave.statusColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '${leave.nombreJours} jour(s)',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                              const SizedBox(width: 8),
                              Text(
                                'Du ${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateDebut))} au ${DateFormat('dd/MM/yyyy').format(DateTime.parse(leave.dateFin))}',
                              ),
                            ],
                          ),
                          if (leave.motif != null && leave.motif!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Motif:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.grey,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(leave.motif!),
                                ],
                              ),
                            ),
                          ],
                          if (leave.commentaireAdmin != null && leave.commentaireAdmin!.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Commentaire admin:',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.blue,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(leave.commentaireAdmin!),
                                ],
                              ),
                            ),
                          ],
                          if (leave.statut == 'en_attente') ...[
                            const SizedBox(height: 12),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _processLeave(leave, 'reject'),
                                  icon: const Icon(Icons.close, color: Colors.red),
                                  label: const Text('Refuser', style: TextStyle(color: Colors.red)),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton.icon(
                                  onPressed: () => _processLeave(leave, 'approve'),
                                  icon: const Icon(Icons.check, color: Colors.white),
                                  label: const Text('Approuver', style: TextStyle(color: Colors.white)),
                                  style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                                ),
                              ],
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            'Demandé le ${DateFormat('dd/MM/yyyy à HH:mm').format(DateTime.parse(leave.createdAt))}',
                            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ONGLET PARAMÈTRES
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Paramètres Système', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
          SizedBox(height: 24),
          Expanded(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.settings, size: 64, color: Colors.grey),
                  SizedBox(height: 16),
                  Text('Configuration du système', style: TextStyle(fontSize: 18, color: Colors.grey)),
                  SizedBox(height: 8),
                  Text('Gestion des paramètres globaux et permissions', style: TextStyle(color: Colors.grey)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}