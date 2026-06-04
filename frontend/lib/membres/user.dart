import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/inscription/photo.dart';
import 'package:savtontine1/config.dart';

class MembrePage extends StatefulWidget {
  const MembrePage({super.key});

  @override
  State<MembrePage> createState() => _MembrePageState();
}

class _MembrePageState extends State<MembrePage> {
  File? _profilePhoto;
  final Color drawerColor = const Color(0xFF5A5A7A);
  final String apiUrl = AppConfig.baseUrl;

  List<Map<String, dynamic>> members = [];
  bool _isLoading = true;
  String _tontineId = '';
  String _tontineNom = 'Ma Tontine';

  Map<String, dynamic> _creator = {};

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
    _loadTontineAndMembers();
    _loadCreatorInfo();
  }

  Future<void> _loadCreatorInfo() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final photoPath = prefs.getString('profile_photo_path');
      final userPrenom = prefs.getString('user_prenom') ?? '';
      final userNom = prefs.getString('user_nom') ?? '';
      final userDate = prefs.getString('user_date_inscription') ?? 'N/A';

      setState(() {
        _creator = {
          'prenom': userPrenom,
          'nom': userNom,
          'name': '${userPrenom} ${userNom}'.trim(),
          'photoPath': photoPath,
          'date': userDate,
          'role': 'administrateur',
        };
      });
    } catch (e) {
      debugPrint('Erreur chargement créateur: $e');
    }
  }

  Future<void> _loadTontineAndMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final tontineId = prefs.getString('tontine_id') ?? '';
    final tontineNom = prefs.getString('tontine_nom') ?? 'Ma Tontine';

    setState(() {
      _tontineId = tontineId;
      _tontineNom = tontineNom;
    });

    if (tontineId.isNotEmpty) {
      await _fetchMembers(tontineId);
    } else {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchMembers(String tontineId) async {
    try {
      final response = await http.get(
        Uri.parse('$apiUrl/tontines/$tontineId/membres'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          members = data.map((m) => {
            'membre_id': m['membre_id']?.toString() ?? '',
            'name': '${m['prenom'] ?? ''} ${m['nom'] ?? ''}'.trim(),
            'prenom': m['prenom'] ?? '',
            'nom': m['nom'] ?? '',
            'photo': m['photo'] ?? '',
            'role': m['role'] ?? 'membre',
            'date': m['date_adhesion'] ?? 'N/A',
            'isPaid': m['statut'] == 'paye' || m['statut'] == 'actif',
          }).toList();
          _isLoading = false;
        });
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _addMember(String prenom, String nom, String email, {String role = 'membre'}) async {
    if (_tontineId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Aucune tontine active'), backgroundColor: Colors.red),
      );
      return;
    }

    try {
      final checkResponse = await http.get(
        Uri.parse('$apiUrl/users/check-email?email=$email'),
      );

      if (checkResponse.statusCode == 200) {
        final checkData = jsonDecode(checkResponse.body);

        if (checkData['exists'] == false) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Cet email n\'est pas encore inscrit. L\'utilisateur doit d\'abord créer un compte.'),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 4),
              ),
            );
          }
          return;
        }
      }

      final response = await http.post(
        Uri.parse('$apiUrl/tontines/$_tontineId/membres'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'prenom': prenom,
          'nom': nom,
          'email': email,
          'role': role,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Membre ajouté'), backgroundColor: Colors.green),
        );
        await _fetchMembers(_tontineId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(data['message'] ?? 'Erreur'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de connexion'), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _deleteMember(String membreId, String name) async {
    try {
      final response = await http.delete(
        Uri.parse('$apiUrl/membres/$membreId'),
      );

      if (response.statusCode == 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$name supprimé'), backgroundColor: Colors.green),
        );
        await _fetchMembers(_tontineId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Erreur suppression'), backgroundColor: Colors.red),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur de connexion'), backgroundColor: Colors.red),
      );
    }
  }

  void _showAddMemberDialog() {
    final prenomController = TextEditingController();
    final nomController = TextEditingController();
    final emailController = TextEditingController();
    bool isAdmin = false;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            title: Text('Ajouter un membre', style: GoogleFonts.roboto(fontWeight: FontWeight.bold)),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: prenomController,
                    decoration: InputDecoration(
                      labelText: 'Prénom',
                      prefixIcon: const Icon(Icons.person),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: nomController,
                    decoration: InputDecoration(
                      labelText: 'Nom',
                      prefixIcon: const Icon(Icons.person_outline),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: InputDecoration(
                      labelText: 'Email',
                      prefixIcon: const Icon(Icons.email),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                      helperText: 'Email doit être déjà inscrit',
                      helperStyle: TextStyle(color: Colors.grey[600], fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: isAdmin ? Colors.amber[50] : Colors.grey[100],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isAdmin ? Colors.amber[400]! : Colors.grey[300]!,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isAdmin ? Icons.admin_panel_settings : Icons.person,
                          color: isAdmin ? Colors.amber[700] : Colors.grey[600],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAdmin ? 'Administrateur' : 'Membre',
                                style: GoogleFonts.roboto(
                                  fontWeight: FontWeight.w600,
                                  color: isAdmin ? Colors.amber[800] : Colors.black87,
                                ),
                              ),
                              Text(
                                isAdmin ? 'Peut gérer la tontine' : 'Membre standard',
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: isAdmin,
                          onChanged: (value) {
                            setDialogState(() => isAdmin = value);
                          },
                          activeColor: Colors.amber[700],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('Annuler', style: GoogleFonts.roboto()),
              ),
              ElevatedButton(
                onPressed: () {
                  if (prenomController.text.isNotEmpty &&
                      nomController.text.isNotEmpty &&
                      emailController.text.isNotEmpty) {
                    _addMember(
                      prenomController.text.trim(),
                      nomController.text.trim(),
                      emailController.text.trim(),
                      role: isAdmin ? 'administrateur' : 'membre',
                    );
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF222222),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('Ajouter', style: GoogleFonts.roboto()),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _loadProfilePhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_photo_path');
    if (path != null && File(path).existsSync()) {
      setState(() => _profilePhoto = File(path));
    }
  }

  Future<void> _allerAPhotoPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PhotoPage()),
    );
    await _loadProfilePhoto();
    await _loadCreatorInfo();
  }

  void _modifierMembre(int index) {
    final membre = members[index];
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Modifier ${membre['name']}', style: GoogleFonts.roboto(fontWeight: FontWeight.w600)),
        content: Text('Fonctionnalité de modification à implémenter', style: GoogleFonts.roboto()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Fermer', style: GoogleFonts.roboto()),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final int totalMembres = members.length;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        leading: Builder(
          builder: (context) => Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () => Scaffold.of(context).openDrawer(),
              borderRadius: BorderRadius.circular(8),
              splashColor: Colors.grey.withOpacity(0.4),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                child: const Icon(Icons.menu, color: Colors.black87, size: 24),
              ),
            ),
          ),
        ),
        title: Text(
          'MEMBRES',
          style: GoogleFonts.roboto(
            color: Colors.black87,
            fontSize: 18,
            fontWeight: FontWeight.bold,
            letterSpacing: 1.0,
          ),
        ),
        actions: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _allerAPhotoPage,
              borderRadius: BorderRadius.circular(20),
              splashColor: Colors.grey.withOpacity(0.4),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 16,
                  backgroundColor: Colors.grey[300],
                  backgroundImage: _profilePhoto != null
                      ? FileImage(_profilePhoto!)
                      : const NetworkImage('https://via.placeholder.com/40') as ImageProvider,
                  onBackgroundImageError: (_, __) {},
                  child: _profilePhoto == null
                      ? const Icon(Icons.person, size: 16, color: Colors.grey)
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      drawer: Drawer(
        child: Container(
          color: drawerColor,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                decoration: BoxDecoration(color: drawerColor),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: _allerAPhotoPage,
                          child: CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white,
                            backgroundImage: _profilePhoto != null
                                ? FileImage(_profilePhoto!)
                                : null,
                            child: _profilePhoto == null
                                ? Icon(Icons.account_balance, size: 30, color: Colors.amber[700])
                                : null,
                          ),
                        ),
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => Navigator.pop(context),
                            borderRadius: BorderRadius.circular(8),
                            hoverColor: Colors.white.withOpacity(0.1),
                            child: Container(
                              width: 40,
                              height: 40,
                              child: const Icon(Icons.more_vert, color: Colors.white, size: 24),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'SAVTONTINE',
                      style: GoogleFonts.roboto(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Membre',
                      style: GoogleFonts.roboto(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              _buildMenuItem(
                icon: Icons.account_balance_wallet,
                title: 'Tontine',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => AccTontinePage(
                        nomTontine: _tontineNom,
                        nombreMembres: totalMembres.toString(),
                        montant: '50000',
                        dateCreation: '07/04/2026',
                        role: 'Admin',
                      ),
                    ),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.admin_panel_settings,
                title: 'Administrateur',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const Admin()),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.people,
                title: 'Membres',
                onTap: () => Navigator.pop(context),
              ),
              _buildMenuItem(
                icon: Icons.payments,
                title: 'Cotisation',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const CotisationPage()),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.history,
                title: 'Historique',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const HistoriqueCotisationsPage()),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.warning_amber_rounded,
                title: 'Pénalité',
                onTap: () => Navigator.pop(context),
              ),
              _buildMenuItem(
                icon: Icons.money_off,
                title: 'Emprunt',
                onTap: () => Navigator.pop(context),
              ),
              _buildMenuItem(
                icon: Icons.shuffle,
                title: 'Tirage directe',
                onTap: () => Navigator.pop(context),
              ),
              const Divider(height: 1, color: Colors.white24),
              _buildMenuItem(
                icon: Icons.settings,
                title: 'Paramètre',
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _tontineId.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.account_balance_wallet_outlined, size: 48, color: Colors.grey[400]),
                      const SizedBox(height: 12),
                      Text(
                        'Aucune tontine active',
                        style: GoogleFonts.roboto(color: Colors.grey[600], fontSize: 16),
                      ),
                    ],
                  ),
                )
              : SingleChildScrollView(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        const SizedBox(height: 16),
                        // ✅ ROW SANS LA CARTE ÉCHÉANCE
                        Row(
                          children: [
                            _buildStatCard(
                              label: 'Membres',
                              value: '$totalMembres',
                              icon: Icons.people,
                            ),
                            const SizedBox(width: 8),
                            _buildStatCard(
                              label: 'Total cotisé',
                              value: '0 fcfa',
                              icon: Icons.bar_chart,
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (_creator.isNotEmpty)
                          Container(
                            width: double.infinity,
                            margin: const EdgeInsets.only(bottom: 16),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFF5A5A7A),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              children: [
                                CircleAvatar(
                                  radius: 28,
                                  backgroundColor: Colors.white,
                                  backgroundImage: _creator['photoPath'] != null
                                      ? FileImage(File(_creator['photoPath']))
                                      : null,
                                  child: _creator['photoPath'] == null
                                      ? Text(
                                          _initialsFromName(_creator['name'] ?? ''),
                                          style: const TextStyle(
                                            color: Color(0xFF5A5A7A),
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                          ),
                                        )
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        _creator['name']?.isNotEmpty == true
                                            ? _creator['name']
                                            : 'Administrateur',
                                        style: GoogleFonts.roboto(
                                          color: Colors.white,
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Inscrit le: ${_creator['date'] ?? 'N/A'}',
                                        style: GoogleFonts.roboto(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.shade700,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    'ADMIN',
                                    style: GoogleFonts.roboto(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Liste des membres',
                              style: GoogleFonts.roboto(
                                color: Colors.black87,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            GestureDetector(
                              onTap: _showAddMemberDialog,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF222222),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(Icons.add, color: Colors.white, size: 20),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (members.isEmpty)
                          Center(
                            child: Text(
                              'Aucun membre ajouté',
                              style: GoogleFonts.roboto(color: Colors.grey[600], fontSize: 14),
                            ),
                          )
                        else
                          ...members.asMap().entries.map((entry) {
                            final index = entry.key;
                            final member = entry.value;
                            final membreId = member['membre_id'] ?? '';

                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Dismissible(
                                key: Key('membre-$index-${member['name']}'),
                                background: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.blue[600],
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.centerLeft,
                                  padding: const EdgeInsets.only(left: 20),
                                  child: const Icon(Icons.edit, color: Colors.white, size: 24),
                                ),
                                secondaryBackground: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.red[600],
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.centerRight,
                                  padding: const EdgeInsets.only(right: 20),
                                  child: const Icon(Icons.delete, color: Colors.white, size: 24),
                                ),
                                confirmDismiss: (direction) async {
                                  if (direction == DismissDirection.startToEnd) {
                                    _modifierMembre(index);
                                    return false;
                                  } else if (direction == DismissDirection.endToStart) {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                        title: Text('Supprimer', style: GoogleFonts.roboto(fontWeight: FontWeight.w600)),
                                        content: Text('Voulez-vous vraiment supprimer ${member['name']} ?', style: GoogleFonts.roboto()),
                                        actions: [
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, false),
                                            child: Text('Annuler', style: GoogleFonts.roboto()),
                                          ),
                                          TextButton(
                                            onPressed: () => Navigator.pop(context, true),
                                            child: Text('Supprimer', style: GoogleFonts.roboto(color: Colors.red)),
                                          ),
                                        ],
                                      ),
                                    );
                                    return confirm ?? false;
                                  }
                                  return false;
                                },
                                onDismissed: (direction) {
                                  if (direction == DismissDirection.endToStart && membreId.isNotEmpty) {
                                    _deleteMember(membreId, member['name']);
                                  }
                                },
                                child: _buildMemberTile(
                                  name: member['name'],
                                  date: member['date'],
                                  role: member['role'],
                                  photo: member['photo'],
                                  isPaid: member['isPaid'],
                                ),
                              ),
                            );
                          }).toList(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        hoverColor: Colors.white.withOpacity(0.1),
        highlightColor: Colors.white.withOpacity(0.2),
        child: ListTile(
          leading: Icon(icon, color: Colors.white, size: 24),
          title: Text(
            title,
            style: GoogleFonts.roboto(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
    double valueSize = 16,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 6),
        decoration: BoxDecoration(
          color: Colors.grey[200],
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  style: GoogleFonts.roboto(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(icon, size: 14, color: Colors.blue[700]),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.roboto(
                fontSize: valueSize,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMemberTile({
    required String name,
    required String date,
    required String role,
    required String photo,
    required bool isPaid,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: role == 'admin' || role == 'administrateur'
                ? Colors.amber.shade700
                : Colors.brown.shade900,
            backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
            child: photo.isEmpty
                ? Text(
                    _initialsFromName(name),
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
                  )
                : null,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: GoogleFonts.roboto(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Ajouté le: $date',
                  style: GoogleFonts.roboto(
                    fontSize: 11,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
          if (role == 'admin' || role == 'administrateur')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.amber.shade100,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'ADMIN',
                style: GoogleFonts.roboto(
                  color: Colors.amber.shade900,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _initialsFromName(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return '';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return (parts[0][0] + parts[1][0]).toUpperCase();
  }
}