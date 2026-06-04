import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savtontine1/administrateur/inscrit.dart';
import 'package:savtontine1/inscription/photo.dart';
import 'package:savtontine1/emprunt/empruntpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/membres/user.dart';
import 'package:savtontine1/penalite/penalitepage.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/inscription/connexion.dart'; // ← AJUSTE LE CHEMIN VERS TA ConnexionPage
import 'package:savtontine1/services/auth_service.dart';
import 'package:savtontine1/membres/TontineDetailPage.dart'; // ←
 // ← AJUSTE LE CHEMIN VERS TON ApiService

class VoirTontinePage extends StatefulWidget {
  const VoirTontinePage({super.key});

  @override
  State<VoirTontinePage> createState() => _VoirTontinePageState();
}

class _VoirTontinePageState extends State<VoirTontinePage> {
  File? _profilePhoto;
  List<Map<String, dynamic>> _tontines = [];
  String? _userRole;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
    _loadUserRole();
    _fetchTontines(); // ← Appel API au lieu de SharedPreferences
  }

  // ─── CHARGEMENT DU RÔLE UTILISATEUR ───
  Future<void> _loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _userRole = prefs.getString('user_role') ?? 'membre';
      });
    }
  }

  // ─── APPEL API : RÉCUPÉRER LES TONTINES ───
  Future<void> _fetchTontines() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final response = await ApiService.get('/mes-tontines');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> tontines = data['tontines'] ?? [];

        if (mounted) {
          setState(() {
            _tontines = tontines.map((e) => Map<String, dynamic>.from(e)).toList();
            _isLoading = false;
          });
        }
      } else if (response.statusCode == 401 || response.statusCode == 403) {
        // Token expiré → déconnexion
        _logout();
      } else {
        throw Exception('Erreur serveur : ${response.statusCode}');
      }
    } catch (e) {
      debugPrint('Erreur fetch tontines: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ─── DÉCONNEXION (token expiré ou bouton) ───
  Future<void> _logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (_) => const ConnexionPage()),
        (route) => false,
      );
    }
  }

  // ─── PHOTO DE PROFIL ───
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

  // ─── NAVIGATION VERS LE DÉTAIL D'UNE TONTINE ───
  void _ouvrirTontine(Map<String, dynamic> tontine) {
    // Le rôle dans CETTE tontine (différent du rôle global utilisateur)
    final String roleDansTontine = tontine['role'] ?? 'membre';

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AccTontinePage(
          nomTontine: tontine['nom'] ?? '',
          nombreMembres: (tontine['nombre_membres'] ?? tontine['nombreMembres'] ?? '0').toString(),
          montant: (tontine['montant'] ?? '0').toString(),
          dateCreation: tontine['date_creation'] ?? tontine['dateCreation'] ?? '',
          tontineId: tontine['id'].toString(),
          role: tontine['role']?? tontine['role']??'',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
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
        title: Text(
          'TONTINE',
          style: GoogleFonts.roboto(
            color: Colors.black87,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        actions: [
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
          color: const Color(0xFF5A5A7A),
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
                decoration: const BoxDecoration(color: Color(0xFF5A5A7A)),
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
                      _tontines.isNotEmpty
                          ? '${_tontines.length} tontine(s)'
                          : 'Aucune tontine',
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
                onTap: () => Navigator.pop(context),
              ),
              _buildMenuItem(
                icon: Icons.people,
                title: 'Membres',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const MembrePage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.history,
                title: 'Historique',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const HistoriqueCotisationsPage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.warning,
                title: 'Penalite',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const PenalitePage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.money_off,
                title: 'Emprunt',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const EmpruntPage()));
                },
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
              // ✅ Bouton déconnexion ajouté
              _buildMenuItem(
                icon: Icons.logout,
                title: 'Déconnexion',
                onTap: _logout,
              ),
            ],
          ),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 12),
            Center(
              child: Text(
                _tontines.isNotEmpty
                    ? '${_tontines.length} tontine(s) active(s)'
                    : 'Aucune tontine active',
                style: GoogleFonts.roboto(
                  color: _tontines.isNotEmpty ? Colors.green : Colors.grey[600],
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 20),
            // CARTE SOLDE TOTAL
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: const Color(0xFF5A5A7A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Solde de cotisation',
                        style: GoogleFonts.roboto(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Text('💰', style: TextStyle(fontSize: 16)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _tontines.isNotEmpty
                            ? (_tontines.first['montant'] ?? '0').toString()
                            : '0',
                        style: GoogleFonts.roboto(
                          color: Colors.white,
                          fontSize: 36,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          'FCFA',
                          style: GoogleFonts.roboto(
                            color: Colors.white70,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : _tontines.isEmpty
                      ? Center(
                          child: Text(
                            'Aucune tontine créée',
                            style: GoogleFonts.roboto(
                              fontSize: 16,
                              color: Colors.grey[500],
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: _tontines.length,
                          itemBuilder: (context, index) {
                            final tontine = _tontines[index];
                            final String nomTontine = tontine['nom'] ?? 'Sans nom';

                            return GestureDetector(
                              onTap: () => _ouvrirTontine(tontine),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF9AB4D4),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            nomTontine,
                                            style: GoogleFonts.roboto(
                                              color: Colors.black87,
                                              fontSize: 14,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            '${tontine['nombre_membres'] ?? tontine['nombreMembres'] ?? '0'} membres · ${tontine['date_creation'] ?? tontine['dateCreation'] ?? ''}',
                                            style: GoogleFonts.roboto(
                                              color: Colors.black54,
                                              fontSize: 11,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Text(
                                      '${tontine['montant'] ?? '0'}f',
                                      style: GoogleFonts.roboto(
                                        color: Colors.black87,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: Colors.black54,
                                      size: 20,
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
}