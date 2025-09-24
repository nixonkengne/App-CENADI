import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialisation des locales (exemple pour français)
  await initializeDateFormatting('fr_FR', null);

}

class AdminApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'App Gestion Présence',
      locale: Locale('fr', 'FR'),
      supportedLocales: [
        const Locale('en', 'US'),
        const Locale('fr', 'FR'),
      ],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: AdminDashboard(),
    );
  }
}


// Modèles de données améliorés
class Employee {
  final String id;
  final String nom;
  final String prenom;
  final String matricule;
  final String poste;
  final String email;
  final String telephone;
  final DateTime dateEmbauche;
  final String departement;
  final double salaire;
  String? heureArrivee;
  String? heureDepart;
  String? datePointage;
  bool isPresent;
  final List<AttendanceRecord> historique;

  Employee({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.matricule,
    required this.poste,
    required this.email,
    required this.telephone,
    required this.dateEmbauche,
    required this.departement,
    required this.salaire,
    this.heureArrivee,
    this.heureDepart,
    this.datePointage,
    this.isPresent = false,
    List<AttendanceRecord>? historique,
  }) : historique = historique ?? [];

  String get nomComplet => '$prenom $nom';
  String get initiales => '${prenom[0]}${nom[0]}';

  String get tempsTravaille {
    if (heureArrivee == null || heureDepart == null) return "En cours";
    try {
      final arrivee = DateFormat('HH:mm:ss').parse(heureArrivee!);
      final depart = DateFormat('HH:mm:ss').parse(heureDepart!);
      final duree = depart.difference(arrivee);
      return "${duree.inHours}h ${duree.inMinutes % 60}min";
    } catch (e) {
      return "N/A";
    }
  }

  double get tauxPresence {
    if (historique.isEmpty) return 0.0;
    final presents = historique.where((h) => h.present).length;
    return (presents / historique.length) * 100;
  }
}

class AttendanceRecord {
  final DateTime date;
  final String? heureArrivee;
  final String? heureDepart;
  final bool present;
  final String? motifAbsence;

  AttendanceRecord({
    required this.date,
    this.heureArrivee,
    this.heureDepart,
    this.present = false,
    this.motifAbsence,
  });
}

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with TickerProviderStateMixin {
  int _selectedIndex = 0;
  String _searchQuery = '';
  Employee? _selectedEmployee;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _generateSampleAttendance();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Données d'exemple améliorées
  final List<Employee> _employees = [
    Employee(
      id: '001',
      nom: 'KENGNE',
      prenom: 'Nixon',
      matricule: 'EMP-001',
      poste: 'Développeur Senior',
      email: 'nixon@cenadi.cm',
      telephone: '+237 690 123 456',
      dateEmbauche: DateTime(2022, 3, 15),
      departement: 'IT',
      salaire: 850000,
      heureArrivee: '08:30:00',
      datePointage: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      isPresent: true,
    ),
    Employee(
      id: '002',
      nom: 'MBALLA',
      prenom: 'Marie',
      matricule: 'EMP-002',
      poste: 'UI/UX Designer',
      email: 'marie@cenadi.cm',
      telephone: '+237 677 987 654',
      dateEmbauche: DateTime(2023, 1, 10),
      departement: 'Design',
      salaire: 650000,
      heureArrivee: '08:15:00',
      heureDepart: '17:30:00',
      datePointage: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      isPresent: false,
    ),
    Employee(
      id: '003',
      nom: 'NGUEMA',
      prenom: 'Paul',
      matricule: 'EMP-003',
      poste: 'Chef de Projet',
      email: 'paul@cenadi.cm',
      telephone: '+237 655 111 222',
      dateEmbauche: DateTime(2021, 8, 5),
      departement: 'Management',
      salaire: 950000,
      heureArrivee: '07:45:00',
      datePointage: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      isPresent: true,
    ),
    Employee(
      id: '004',
      nom: 'TCHOUA',
      prenom: 'Sandra',
      matricule: 'EMP-004',
      poste: 'Comptable',
      email: 'sandra@cenadi.cm',
      telephone: '+237 698 555 777',
      dateEmbauche: DateTime(2022, 11, 20),
      departement: 'Finance',
      salaire: 550000,
      heureArrivee: '08:00:00',
      datePointage: DateFormat('dd/MM/yyyy').format(DateTime.now()),
      isPresent: true,
    ),
  ];

  void _generateSampleAttendance() {
    for (var employee in _employees) {
      for (int i = 30; i > 0; i--) {
        final date = DateTime.now().subtract(Duration(days: i));
        if (date.weekday <= 5) { // Jours ouvrables seulement
          employee.historique.add(
            AttendanceRecord(
              date: date,
              heureArrivee: DateTime.now().hour > 8
                  ? '08:${(15 + (i % 45)).toString().padLeft(2, '0')}:00'
                  : null,
              heureDepart: DateTime.now().hour > 17
                  ? '17:${(30 + (i % 30)).toString().padLeft(2, '0')}:00'
                  : null,

              present: i % 8 != 0, // 87.5% de présence
            ),
          );
        }
      }
    }
  }

  List<Employee> get _filteredEmployees {
    if (_searchQuery.isEmpty) return _employees;
    return _employees.where((emp) =>
    emp.nomComplet.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        emp.matricule.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        emp.poste.toLowerCase().contains(_searchQuery.toLowerCase()) ||
        emp.departement.toLowerCase().contains(_searchQuery.toLowerCase())
    ).toList();
  }

  int get _totalEmployees => _employees.length;
  int get _presentEmployees => _employees.where((e) => e.isPresent).length;
  int get _absentEmployees => _totalEmployees - _presentEmployees;
  double get _averageAttendance => _employees.fold(0.0, (sum, emp) => sum + emp.tauxPresence) / _employees.length;

  Widget _buildSidebar() {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.indigo.shade800, Colors.indigo.shade900],
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(2, 0),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.business_center, color: Colors.white, size: 32),
                      SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CENADI Admin',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'Gestion des Ressources',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.white,
                        child: Icon(Icons.person, color: Colors.indigo),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Admin CENADI',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Administrateur',
                              style: TextStyle(
                                color: Colors.white70,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.settings, color: Colors.white70),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                _buildNavItem(0, Icons.dashboard_outlined, Icons.dashboard, 'Tableau de bord'),
                _buildNavItem(1, Icons.people_outline, Icons.people, 'Employés'),
                _buildNavItem(2, Icons.access_time_outlined, Icons.access_time, 'Pointages'),
                _buildNavItem(3, Icons.assessment_outlined, Icons.assessment, 'Rapports'),
                _buildNavItem(4, Icons.calendar_month_outlined, Icons.calendar_month, 'Planning'),
                _buildNavItem(5, Icons.notifications_outlined, Icons.notifications, 'Notifications'),
                const SizedBox(height: 16),
                const Divider(color: Colors.white24),
                const SizedBox(height: 16),
                _buildNavItem(6, Icons.settings_outlined, Icons.settings, 'Paramètres'),
                _buildNavItem(7, Icons.help_outline, Icons.help, 'Aide'),
                _buildNavItem(8, Icons.logout_outlined, Icons.logout, 'Déconnexion'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNavItem(int index, IconData outlinedIcon, IconData filledIcon, String title) {
    final isSelected = _selectedIndex == index;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        leading: Icon(
          isSelected ? filledIcon : outlinedIcon,
          color: isSelected ? Colors.white : Colors.white70,
          size: 24,
        ),
        title: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : Colors.white70,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
            fontSize: 15,
          ),
        ),
        selected: isSelected,
        selectedTileColor: Colors.white.withOpacity(0.1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        onTap: () => setState(() {
          _selectedIndex = index;
          if (index != 1) _selectedEmployee = null;
        }),
      ),
    );
  }

  Widget _buildStatsCard(String title, String value, IconData icon, Color color, String subtitle) {
    return Expanded(
      child: Card(
        elevation: 8,
        shadowColor: color.withOpacity(0.3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [color.withOpacity(0.1), color.withOpacity(0.05)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(icon, color: Colors.white, size: 24),
                  ),
                  const Spacer(),
                  Text(
                    value,
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDashboardContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Tableau de Bord',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.indigo.shade50,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.indigo.shade200),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.calendar_today, size: 16, color: Colors.indigo),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('EEEE dd MMMM yyyy', 'fr_FR').format(DateTime.now()),
                    style: TextStyle(
                      color: Colors.indigo,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Statistiques principales
        Row(
          children: [
            _buildStatsCard(
              'Total Employés',
              _totalEmployees.toString(),
              Icons.people,
              Colors.blue,
              'Effectif total',
            ),
            const SizedBox(width: 20),
            _buildStatsCard(
              'Présents Aujourd\'hui',
              _presentEmployees.toString(),
              Icons.check_circle,
              Colors.green,
              '${((_presentEmployees / _totalEmployees) * 100).toInt()}% de l\'effectif',
            ),
            const SizedBox(width: 20),
            _buildStatsCard(
              'Absents',
              _absentEmployees.toString(),
              Icons.cancel,
              Colors.red,
              'Non pointés',
            ),
            const SizedBox(width: 20),
            _buildStatsCard(
              'Taux de Présence',
              '${_averageAttendance.toInt()}%',
              Icons.trending_up,
              Colors.orange,
              'Moyenne mensuelle',
            ),
          ],
        ),

        const SizedBox(height: 32),

        // Contenu principal
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Liste des pointages récents
              Expanded(
                flex: 3,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              'Pointages du Jour',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            IconButton(
                              onPressed: () => setState(() {}),
                              icon: const Icon(Icons.refresh),
                              tooltip: 'Actualiser',
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Expanded(child: _buildRecentAttendanceList()),
                      ],
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 20),

              // Panneau latéral avec infos
              Expanded(
                flex: 2,
                child: Column(
                  children: [
                    // Départements
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Présence par Département',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            ..._buildDepartmentStats(),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // Actions rapides
                    Card(
                      elevation: 4,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Actions Rapides',
                              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 16),
                            _buildQuickAction('Nouvel Employé', Icons.person_add, Colors.green),
                            _buildQuickAction('Export Données', Icons.download, Colors.blue),
                            _buildQuickAction('Rapport Mensuel', Icons.assessment, Colors.orange),
                            _buildQuickAction('Paramètres', Icons.settings, Colors.grey),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildRecentAttendanceList() {
    return ListView.builder(
      itemCount: _employees.length,
      itemBuilder: (context, index) {
        final employee = _employees[index];
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.grey[50],
            borderRadius: BorderRadius.circular(12),
            border: const Border(
              left: BorderSide(
                color: Colors.black,
                width: 2,
              ),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: employee.isPresent ? Colors.green.shade100 : Colors.red.shade100,
                child: Text(
                  employee.initiales,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: employee.isPresent ? Colors.green.shade700 : Colors.red.shade700,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      employee.nomComplet,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    Text(
                      '${employee.poste} • ${employee.departement}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 14),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: employee.isPresent ? Colors.green : Colors.red,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      employee.isPresent ? 'Présent' : 'Absent',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    employee.heureArrivee ?? '--:--',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  List<Widget> _buildDepartmentStats() {
    final departments = _employees.fold<Map<String, List<Employee>>>(
      {},
          (map, employee) {
        map.putIfAbsent(employee.departement, () => []).add(employee);
        return map;
      },
    );

    return departments.entries.map((entry) {
      final dept = entry.key;
      final employees = entry.value;
      final present = employees.where((e) => e.isPresent).length;
      final total = employees.length;
      final percentage = (present / total * 100).toInt();

      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(dept, style: const TextStyle(fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('$present/$total'),
              ],
            ),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: present / total,
              backgroundColor: Colors.grey[300],
              valueColor: AlwaysStoppedAnimation(
                percentage > 80 ? Colors.green : percentage > 60 ? Colors.orange : Colors.red,
              ),
            ),
          ],
        ),
      );
    }).toList();
  }

  Widget _buildQuickAction(String title, IconData icon, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(title),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Action: $title')),
          );
        },
      ),
    );
  }

  Widget _buildEmployeesContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Gestion des Employés',
              style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const Spacer(),
            ElevatedButton.icon(
              onPressed: _addEmployee,
              icon: const Icon(Icons.add),
              label: const Text('Nouvel Employé'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Liste des employés
              Expanded(
                flex: _selectedEmployee == null ? 1 : 2,
                child: Card(
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        TextField(
                          decoration: InputDecoration(
                            hintText: 'Rechercher un employé...',
                            prefixIcon: const Icon(Icons.search),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            filled: true,
                            fillColor: Colors.grey[50],
                          ),
                          onChanged: (value) => setState(() => _searchQuery = value),
                        ),
                        const SizedBox(height: 20),
                        Expanded(child: _buildEmployeesList()),
                      ],
                    ),
                  ),
                ),
              ),

              // Détails de l'employé sélectionné
              if (_selectedEmployee != null) ...[
                const SizedBox(width: 20),
                Expanded(
                  flex: 3,
                  child: _buildEmployeeDetails(),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmployeesList() {
    return ListView.builder(
      itemCount: _filteredEmployees.length,
      itemBuilder: (context, index) {
        final employee = _filteredEmployees[index];
        final isSelected = _selectedEmployee?.id == employee.id;

        return Container(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            selected: isSelected,
            selectedTileColor: Colors.indigo.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            leading: CircleAvatar(
              radius: 24,
              backgroundColor: Colors.indigo.shade100,
              child: Text(
                employee.initiales,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.indigo.shade700,
                ),
              ),
            ),
            title: Text(
              employee.nomComplet,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${employee.poste} • ${employee.departement}'),
                Row(
                  children: [
                    Icon(
                      employee.isPresent ? Icons.circle : Icons.circle_outlined,
                      size: 12,
                      color: employee.isPresent ? Colors.green : Colors.red,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      employee.isPresent ? 'Présent' : 'Absent',
                      style: TextStyle(
                        color: employee.isPresent ? Colors.green : Colors.red,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, size: 20),
                  onPressed: () => _editEmployee(employee),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, size: 20),
                  onPressed: () => _deleteEmployee(employee),
                ),
              ],
            ),
            onTap: () => setState(() {
              _selectedEmployee = _selectedEmployee?.id == employee.id ? null : employee;
            }),
          ),
        );
      },
    );
  }

  Widget _buildEmployeeDetails() {
    final employee = _selectedEmployee!;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: DefaultTabController(
        length: 4,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [Colors.indigo.shade600, Colors.indigo.shade700],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 32,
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
                          employee.nomComplet,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          '${employee.poste} • ${employee.matricule}',
                          style: const TextStyle(
                            fontSize: 16,
                            color: Colors.white70,
                          ),
                        ),
                        Container(
                          margin: const EdgeInsets.only(top: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          decoration: BoxDecoration(
                            color: employee.isPresent
                                ? Colors.green.withOpacity(0.2)
                                : Colors.red.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: employee.isPresent ? Colors.green : Colors.red,
                            ),
                          ),
                          child: Text(
                            employee.isPresent ? 'Présent' : 'Absent',
                            style: TextStyle(
                              color: employee.isPresent ? Colors.green : Colors.red,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _selectedEmployee = null),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ],
              ),
            ),

            // Onglets
            Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
              ),
              child: TabBar(
                controller: _tabController,
                labelColor: Colors.indigo,
                unselectedLabelColor: Colors.grey[600],
                indicatorColor: Colors.indigo,
                tabs: const [
                  Tab(text: 'Profil', icon: Icon(Icons.person, size: 20)),
                  Tab(text: 'Pointages', icon: Icon(Icons.access_time, size: 20)),
                  Tab(text: 'Statistiques', icon: Icon(Icons.analytics, size: 20)),
                  Tab(text: 'Documents', icon: Icon(Icons.folder, size: 20)),
                ],
              ),
            ),

            // Contenu des onglets
            Expanded(
              child: TabBarView(
                controller: _tabController,
                children: [
                  _buildProfileTab(employee),
                  _buildAttendanceTab(employee),
                  _buildStatsTab(employee),
                  _buildDocumentsTab(employee),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileTab(Employee employee) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Informations Personnelles',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),

          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    children: [
                      _buildInfoCard('Informations de Base', [
                        _buildInfoRow('Nom complet', employee.nomComplet),
                        _buildInfoRow('Matricule', employee.matricule),
                        _buildInfoRow('Poste', employee.poste),
                        _buildInfoRow('Département', employee.departement),
                        _buildInfoRow('Email', employee.email),
                        _buildInfoRow('Téléphone', employee.telephone),
                      ]),
                      const SizedBox(height: 16),
                      _buildInfoCard('Informations Professionnelles', [
                        _buildInfoRow('Date d\'embauche',
                            DateFormat('dd MMMM yyyy', 'fr_FR').format(employee.dateEmbauche)),
                        _buildInfoRow('Ancienneté',
                            '${DateTime.now().difference(employee.dateEmbauche).inDays ~/ 365} ans'),
                        _buildInfoRow('Salaire',
                            '${NumberFormat('#,###', 'fr_FR').format(employee.salaire)} FCFA'),
                        _buildInfoRow('Statut', employee.isPresent ? 'Présent' : 'Absent'),
                      ]),
                    ],
                  ),
                ),
                const SizedBox(width: 20),
                Expanded(
                  child: Column(
                    children: [
                      _buildInfoCard('Pointage Aujourd\'hui', [
                        _buildInfoRow('Arrivée', employee.heureArrivee ?? 'Non pointé'),
                        _buildInfoRow('Départ', employee.heureDepart ?? 'Non pointé'),
                        _buildInfoRow('Temps travaillé', employee.tempsTravaille),
                        _buildInfoRow('Date', employee.datePointage ?? 'N/A'),
                      ]),
                      const SizedBox(height: 16),
                      _buildInfoCard('Performance', [
                        _buildInfoRow('Taux de présence', '${employee.tauxPresence.toInt()}%'),
                        _buildInfoRow('Jours travaillés', '${employee.historique.where((h) => h.present).length}'),
                        _buildInfoRow('Absences', '${employee.historique.where((h) => !h.present).length}'),
                        _buildInfoRow('Évaluation', employee.tauxPresence > 90 ? 'Excellente' :
                        employee.tauxPresence > 80 ? 'Bonne' : 'À améliorer'),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),
          Row(
            children: [
              ElevatedButton.icon(
                onPressed: () => _editEmployee(employee),
                icon: const Icon(Icons.edit),
                label: const Text('Modifier'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _sendNotification(employee),
                icon: const Icon(Icons.notifications),
                label: const Text('Notifier'),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => _exportEmployeeData(employee),
                icon: const Icon(Icons.download),
                label: const Text('Exporter'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label + ':',
              style: TextStyle(
                color: Colors.grey[600],
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttendanceTab(Employee employee) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Historique des Pointages',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              DropdownButton<String>(
                value: 'Dernier mois',
                items: const [
                  DropdownMenuItem(value: 'Dernier mois', child: Text('Dernier mois')),
                  DropdownMenuItem(value: 'Dernière semaine', child: Text('Dernière semaine')),
                  DropdownMenuItem(value: 'Aujourd\'hui', child: Text('Aujourd\'hui')),
                ],
                onChanged: (value) {},
              ),
            ],
          ),
          const SizedBox(height: 16),

          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Expanded(child: Text('Date', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(child: Text('Arrivée', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(child: Text('Départ', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(child: Text('Durée', style: TextStyle(fontWeight: FontWeight.bold))),
                          Expanded(child: Text('Statut', style: TextStyle(fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        itemCount: employee.historique.length,
                        itemBuilder: (context, index) {
                          final record = employee.historique[index];
                          return Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              border: Border(bottom: BorderSide(color: Colors.grey[300]!)),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(DateFormat('dd/MM/yyyy').format(record.date)),
                                ),
                                Expanded(
                                  child: Text(record.heureArrivee ?? '-'),
                                ),
                                Expanded(
                                  child: Text(record.heureDepart ?? '-'),
                                ),
                                Expanded(
                                  child: Text(_calculateDuration(record.heureArrivee, record.heureDepart)),
                                ),
                                Expanded(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: record.present ? Colors.green.shade100 : Colors.red.shade100,
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      record.present ? 'Présent' : 'Absent',
                                      style: TextStyle(
                                        color: record.present ? Colors.green.shade700 : Colors.red.shade700,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatsTab(Employee employee) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Statistiques Personnelles',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 24),

          Row(
            children: [
              _buildStatCard(
                'Taux de Présence',
                '${employee.tauxPresence.toInt()}%',
                Icons.trending_up,
                Colors.green,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                'Jours Travaillés',
                '${employee.historique.where((h) => h.present).length}',
                Icons.work,
                Colors.blue,
              ),
              const SizedBox(width: 16),
              _buildStatCard(
                'Absences',
                '${employee.historique.where((h) => !h.present).length}',
                Icons.event_busy,
                Colors.red,
              ),
            ],
          ),

          const SizedBox(height: 24),

          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Évolution Mensuelle',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Expanded(
                      child: Center(
                        child: Text(
                          'Graphique de performance\n(À implémenter avec Flutter Charts)',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              Text(
                title,
                style: const TextStyle(fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDocumentsTab(Employee employee) {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'Documents',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              ElevatedButton.icon(
                onPressed: () => _uploadDocument(employee),
                icon: const Icon(Icons.upload_file),
                label: const Text('Ajouter Document'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.indigo,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),

          Expanded(
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildDocumentItem('Contrat de Travail', 'PDF', '250 KB', Icons.description),
                    _buildDocumentItem('CV', 'PDF', '180 KB', Icons.person),
                    _buildDocumentItem('Certificat Médical', 'PDF', '120 KB', Icons.local_hospital),
                    _buildDocumentItem('Pièce d\'Identité', 'JPG', '320 KB', Icons.badge),

                    const Spacer(),

                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.folder_open, size: 48, color: Colors.grey[400]),
                          const SizedBox(height: 8),
                          Text(
                            'Glissez-déposez vos documents ici\nou cliquez sur "Ajouter Document"',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentItem(String name, String type, String size, IconData icon) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey[300]!),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(icon, color: Colors.indigo),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text('$type • $size', style: TextStyle(color: Colors.grey[600], fontSize: 12)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.download, size: 20),
            onPressed: () => _downloadDocument(name),
          ),
          IconButton(
            icon: const Icon(Icons.delete, size: 20, color: Colors.red),
            onPressed: () => _deleteDocument(name),
          ),
        ],
      ),
    );
  }

  String _calculateDuration(String? arrival, String? departure) {
    if (arrival == null || departure == null) return '-';
    try {
      final arr = DateFormat('HH:mm:ss').parse(arrival);
      final dep = DateFormat('HH:mm:ss').parse(departure);
      final duration = dep.difference(arr);
      return "${duration.inHours}h${duration.inMinutes % 60}min";
    } catch (e) {
      return '-';
    }
  }

  // Actions et méthodes utilitaires
  void _addEmployee() {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Nouvel Employé',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              const Text('Formulaire d\'ajout d\'employé complet (à implémenter)'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Ajouter'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _editEmployee(Employee employee) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          width: 600,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Modifier ${employee.nomComplet}',
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Text('Formulaire de modification pour ${employee.nomComplet}'),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Annuler'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Sauvegarder'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _deleteEmployee(Employee employee) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer ${employee.nomComplet} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showMessage('Employé supprimé avec succès');
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _sendNotification(Employee employee) {
    _showMessage('Notification envoyée à ${employee.nomComplet}');
  }

  void _exportEmployeeData(Employee employee) {
    _showMessage('Export des données de ${employee.nomComplet} en cours...');
  }

  void _uploadDocument(Employee employee) {
    _showMessage('Fonction d\'upload de document (à implémenter)');
  }

  void _downloadDocument(String name) {
    _showMessage('Téléchargement de $name...');
  }

  void _deleteDocument(String name) {
    _showMessage('Document $name supprimé');
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[100],
      body: Row(
        children: [
          _buildSidebar(),
          Expanded(
            child: Container(
              padding: const EdgeInsets.all(24),
              child: _selectedIndex == 0
                  ? _buildDashboardContent()
                  : _selectedIndex == 1
                  ? _buildEmployeesContent()
                  : Center(
                child: Text(
                  'Fonctionnalité en développement',
                  style: TextStyle(
                    fontSize: 18,
                    color: Colors.grey[600],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}