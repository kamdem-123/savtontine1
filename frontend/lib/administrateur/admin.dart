// admin.dart - NOM DEPUIS API + NAVBAR ACCTONTINE
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/administrateur/inscrit.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/emprunt/empruntpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/inscription/photo.dart';
import 'package:savtontine1/membres/user.dart';
import 'package:savtontine1/penalite/penalitepage.dart';
import 'package:savtontine1/tiragedirect/tiragepage.dart';
import 'package:savtontine1/config.dart';

class Admin extends StatefulWidget {
  const Admin({super.key});

  @override
  State<Admin> createState() => _AdminState();
}

class _AdminState extends State<Admin> {
  File? _profilePhoto;
  List<Map<String, dynamic>> users = [];
  bool _isLoadingUsers = true;

  String _userName = '';
  String _userPrenom = '';
  String _userNom = '';
  String _userDateNaissance = '';
  String _userRole = '';

  String _tontineNom = '';
  String _tontineId = '';
  String _tontineMontant = '';
  String _tontineDateCreation = '';
  String _tontineNombreMembres = '';

  final String apiUrl = AppConfig.baseUrl;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();

    final prenom = prefs.getString('user_prenom') ?? '';
    final nom = prefs.getString('user_nom') ?? '';
    final dateNaissance = prefs.getString('user_date_naissance') ?? '';
    final role = prefs.getString('user_role') ?? '';

    final tontineNom = prefs.getString('tontine_nom') ?? '';
    final tontineId = prefs.getString('tontine_id') ?? '';
    final tontineMontant = prefs.getString('tontine_montant') ?? '';
    final tontineDate = prefs.getString('tontine_date_creation') ?? '';
    final tontineNbr = prefs.getString('tontine_nombre_membres') ?? '';

    setState(() {
      _userPrenom = prenom;
      _userNom = nom;
      _userName = prenom.isNotEmpty && nom.isNotEmpty ? '$prenom $nom' : (prenom.isNotEmpty ? prenom : (nom.isNotEmpty ? nom : ''));
      _userDateNaissance = dateNaissance;
      _userRole = role;

      _tontineNom = tontineNom;
      _tontineId = tontineId;
      _tontineMontant = tontineMontant;
      _tontineDateCreation = tontineDate;
      _tontineNombreMembres = tontineNbr;
    });

    if (tontineId.isNotEmpty) {
      await _fetchMembresFromApi(tontineId);
    } else {
      setState(() => _isLoadingUsers = false);
    }
  }

  Future<void> _fetchMembresFromApi(String tontineId) async {
    try {
      final response = await http.get(
        Uri.parse('$apiUrl/tontines/$tontineId/membres'),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);

        // Cherche le nom du createur (admin) dans la liste
        String createurNom = '';
        for (var m in data) {
          if (m['role'] == 'admin' || m['role'] == 'administrateur') {
            createurNom = '${m['prenom'] ?? ''} ${m['nom'] ?? ''}'.trim();
            break;
          }
        }

        setState(() {
          // ✅ SI API TROUVE LE NOM → L'UTILISE
          // ✅ SINON → GARDE LE NOM DES PREFS (inscription)
          if (createurNom.isNotEmpty) {
            _userName = createurNom;
          } else if (_userPrenom.isNotEmpty || _userNom.isNotEmpty) {
            _userName = '$_userPrenom $_userNom'.trim();
          }

          users = data.map((m) => {
            'name': '${m['prenom'] ?? ''} ${m['nom'] ?? ''}'.trim(),
            'email': m['email'] ?? '',
            'avatarUrl': m['photo'] ?? '',
            'role': m['role'] ?? 'membre',
          }).toList();
          _isLoadingUsers = false;
        });
      } else {
        setState(() => _isLoadingUsers = false);
      }
    } catch (e) {
      setState(() => _isLoadingUsers = false);
    }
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
  }

  void _naviguerVersTontine() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AccTontinePage(
          nomTontine: _tontineNom.isNotEmpty ? _tontineNom : 'Ma Tontine',
          nombreMembres: users.length.toString(),
          montant: _tontineMontant.isNotEmpty ? _tontineMontant : '50000',
          dateCreation: _tontineDateCreation.isNotEmpty ? _tontineDateCreation : '07/04/2026',
          role: 'Admin',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const Color primaryDark = Color(0xFF222222);
    const Color accentOrange = Color(0xFFFFA500);
    const Color emailBlue = Color(0xFF0047AB);
    const Color drawerColor = Color(0xFF5A5A7A);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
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
        title: GestureDetector(
          onTap: _naviguerVersTontine,
          child: Text(
            'TONTINE',
            style: GoogleFonts.roboto(
              color: Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        actions: [
          IconButton(
            onPressed: _naviguerVersTontine,
            icon: const Icon(Icons.account_balance_wallet, color: Colors.black87),
            tooltip: 'Voir ma tontine',
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _allerAPhotoPage,
              borderRadius: BorderRadius.circular(20),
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
                decoration: const BoxDecoration(color: drawerColor),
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
                      _userName.isNotEmpty ? _userName : 'Administrateur',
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
                  _naviguerVersTontine();
                },
              ),
              _buildMenuItem(
                icon: Icons.admin_panel_settings,
                title: 'Administrateur',
                onTap: () => Navigator.pop(context),
              ),
              _buildMenuItem(
                icon: Icons.people,
                title: 'Membres',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const MembrePage()),
                  );
                },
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
                title: 'Penalite',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const PenalitePage()),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.money_off,
                title: 'Emprunt',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const EmpruntPage()),
                  );
                },
              ),
              _buildMenuItem(
                icon: Icons.shuffle,
                title: 'Tirage directe',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const TiragePage()),
                  );
                },
              ),
              const Divider(height: 1, color: Colors.white24),
              _buildMenuItem(
                icon: Icons.settings,
                title: 'Parametre',
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),

              Center(
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const MembrePage()),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryDark,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 28.0, vertical: 12.0),
                  ),
                  child: const Text(
                    'Ajouter',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ActionChip(
                    icon: Icons.savings,
                    label: 'cotisation',
                    background: primaryDark,
                    iconColor: accentOrange,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const CotisationPage())),
                  ),
                  const SizedBox(width: 24),
                  _ActionChip(
                    icon: Icons.warning_amber_rounded,
                    label: 'penalite',
                    background: primaryDark,
                    iconColor: accentOrange,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const PenalitePage())),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ActionChip(
                    icon: Icons.handshake,
                    label: 'emprunt',
                    background: primaryDark,
                    iconColor: accentOrange,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const EmpruntPage())),
                  ),
                  const SizedBox(width: 24),
                  _ActionChip(
                    icon: Icons.auto_mode,
                    label: 'tirage direct',
                    background: primaryDark,
                    iconColor: accentOrange,
                    onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (context) => const TiragePage())),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              if (_tontineId.isEmpty)
                Expanded(
                  child: Center(
                    child: Text(
                      'Aucune tontine. Creez-en une pour voir les membres.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.roboto(
                        color: Colors.grey[500],
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              else ...[
                Text(
                  'Membres de la tontine',
                  style: GoogleFonts.roboto(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _isLoadingUsers
                      ? const Center(child: CircularProgressIndicator())
                      : users.isEmpty
                          ? Center(
                              child: Text(
                                'Aucun membre dans cette tontine',
                                style: GoogleFonts.roboto(color: Colors.grey[600]),
                              ),
                            )
                          : ListView.builder(
                              itemCount: users.length,
                              itemBuilder: (context, index) {
                                final user = users[index];
                                final name = user['name'] ?? '';
                                final email = user['email'] ?? '';
                                final role = user['role'] ?? 'membre';

                                if (name.isEmpty && email.isEmpty) {
                                  return const SizedBox.shrink();
                                }

                                return Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: ListTile(
                                    contentPadding:
                                        const EdgeInsets.symmetric(vertical: 8.0, horizontal: 12),
                                    leading: CircleAvatar(
                                      radius: 26,
                                      backgroundColor: role == 'admin' ||
                                              role == 'administrateur'
                                          ? Colors.amber.shade700
                                          : Colors.brown.shade900,
                                      child: Text(
                                        _initialsFromName(name),
                                        style: const TextStyle(color: Colors.white),
                                      ),
                                    ),
                                    title: Text(
                                      name,
                                      style: const TextStyle(fontWeight: FontWeight.bold),
                                    ),
                                    subtitle: Text(
                                      email,
                                      style: const TextStyle(
                                        color: emailBlue,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    trailing: role == 'admin' ||
                                            role == 'administrateur'
                                        ? Chip(
                                            label: const Text('ADMIN'),
                                            backgroundColor: Colors.amber.shade100,
                                            labelStyle: TextStyle(
                                              color: Colors.amber.shade900,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          )
                                        : null,
                                    onTap: () {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(content: Text('Profil de $name')),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                ),
              ],

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                margin: const EdgeInsets.only(top: 12, bottom: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF5A5A7A),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: _allerAPhotoPage,
                      child: CircleAvatar(
                        radius: 36,
                        backgroundColor: Colors.white,
                        backgroundImage: _profilePhoto != null
                            ? FileImage(_profilePhoto!)
                            : null,
                        child: _profilePhoto == null
                            ? const Icon(Icons.person, size: 36, color: Colors.grey)
                            : null,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _userName.isNotEmpty ? _userName : 'Administrateur',
                            style: GoogleFonts.roboto(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          if (_userDateNaissance.isNotEmpty)
                            Text(
                              'Ne(e) le: $_userDateNaissance',
                              style: GoogleFonts.roboto(
                                color: Colors.white.withOpacity(0.6),
                                fontSize: 12,
                              ),
                            ),
                          if (_userRole.isNotEmpty)
                            Container(
                              margin: const EdgeInsets.only(top: 6),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.amber.shade600,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _userRole.toUpperCase(),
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
                    IconButton(
                      onPressed: _allerAPhotoPage,
                      icon: const Icon(Icons.camera_alt, color: Colors.white70),
                    ),
                  ],
                ),
              ),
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
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        ),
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

class _ActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color background;
  final Color iconColor;
  final VoidCallback onTap;

  const _ActionChip({
    super.key,
    required this.icon,
    required this.label,
    required this.background,
    required this.iconColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 150,
        height: 48,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(28),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: iconColor),
            const SizedBox(width: 10),
            Text(
              label,
              style: const TextStyle(color: Colors.white),
            ),
          ],
        ),
      ),
    );
  }
}