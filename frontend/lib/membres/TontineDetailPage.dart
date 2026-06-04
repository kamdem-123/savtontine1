import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:share_plus/share_plus.dart';
import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/administrateur/adminDetailPage.dart';
import 'package:savtontine1/inscription/photo.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/emprunt/empruntpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/membres/user.dart';
import 'package:savtontine1/penalite/penalitepage.dart';
import 'package:savtontine1/administrateur/accueil.dart';
import 'package:savtontine1/administrateur/inscrit.dart';
import 'package:savtontine1/config.dart';

class MembrePages extends StatefulWidget {
  final String nomTontine;
  final String nombreMembres;
  final String montant;
  final String dateCreation;

  const MembrePages({
    super.key,
    this.nomTontine = '',
    this.nombreMembres = '',
    this.montant = '',
    this.dateCreation = '',
  });

  @override
  State<MembrePages> createState() => _MembrePagesState();
}

class _MembrePagesState extends State<MembrePages> {
  File? _profilePhoto;
  final String apiUrl = AppConfig.baseUrl;
  List<Map<String, dynamic>> _tontines = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
    _loadTontines();
  }

  Future<void> _loadTontines() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final String? tontinesJson = prefs.getString('tontines_list');
      List<Map<String, dynamic>> loaded = [];

      if (tontinesJson != null && tontinesJson.isNotEmpty) {
        try {
          final List<dynamic> decoded = jsonDecode(tontinesJson);
          loaded = decoded
              .where((e) => e is Map)
              .map((e) => Map<String, dynamic>.from(e))
              .where((m) => m.isNotEmpty)
              .toList();

          // ✅ S'assurer que chaque tontine créée localement a le rôle admin
          for (var t in loaded) {
            if (t['role'] == null || t['role'].toString().isEmpty) {
              t['role'] = 'administrateur';
            }
          }
        } catch (e) {
          debugPrint('JSON corrompu dans tontines_list: $e');
          await prefs.remove('tontines_list');
        }
      }

      if (mounted) {
        setState(() {
          _tontines = loaded;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Erreur _loadTontines: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _saveTontines() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('tontines_list', jsonEncode(_tontines));
    } catch (e) {
      debugPrint('Erreur sauvegarde: $e');
    }
  }

  double get _soldeTotal {
    double total = 0;
    for (var t in _tontines) {
      final montantStr = t['montant']?.toString() ?? '0';
      final clean = montantStr.replaceAll('f', '').replaceAll('FCFA', '').trim();
      total += double.tryParse(clean) ?? 0;
    }
    return total;
  }

  Future<void> _loadProfilePhoto() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final path = prefs.getString('profile_photo_path');
      if (path != null && File(path).existsSync()) {
        if (mounted) setState(() => _profilePhoto = File(path));
      }
    } catch (e) {
      debugPrint('Erreur photo: $e');
    }
  }

  Future<void> _allerAPhotoPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PhotoPage()),
    );
    await _loadProfilePhoto();
  }

  void _partagerTontine(BuildContext context, String nomTontine) {
    String lien = 'https://savtontine.app/t/${nomTontine.toLowerCase().replaceAll(' ', '-')}';
    Share.share(
      lien,
      subject: 'Rejoignez ma tontine "$nomTontine" sur SAVTONTINE',
    );
  }

  void _afficherMenuPartage(BuildContext context, String nomTontine) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 16),
            Text(
              'Partager la tontine',
              style: GoogleFonts.roboto(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              leading: Icon(Icons.share, color: Colors.blue[600]),
              title: Text(
                'Partager le lien',
                style: GoogleFonts.roboto(
                  color: Colors.blue[600],
                  fontWeight: FontWeight.w500,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _partagerTontine(context, nomTontine);
              },
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _ouvrirTontine(Map<String, dynamic> tontine) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminDetailPage(tontine: tontine),
      ),
    );
  }

  void _modifierElement(int index) async {
    final tontine = _tontines[index];
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => InscritPage(
          nomTontineInitial: tontine['nom'] ?? '',
          nombreMembresInitial: tontine['nombreMembres']?.toString() ?? '',
          montantInitial: tontine['montant']?.toString() ?? '',
          dateCreationInitiale: tontine['dateCreation'] ?? '',
        ),
      ),
    );

    if (result != null && result is Map<String, dynamic>) {
      if (mounted) {
        setState(() {
          _tontines[index]['nom'] = result['nom'] ?? _tontines[index]['nom'];
          _tontines[index]['nombreMembres'] = result['nombreMembres'] ?? _tontines[index]['nombreMembres'];
          _tontines[index]['montant'] = result['montant'] ?? _tontines[index]['montant'];
          _tontines[index]['dateCreation'] = result['dateCreation'] ?? _tontines[index]['dateCreation'];
        });
      }
      await _saveTontines();

      final tontineId = tontine['id']?.toString() ?? '';
      if (tontineId.isNotEmpty) {
        try {
          final response = await http.put(
            Uri.parse('$apiUrl/tontines/$tontineId'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'nom': result['nom'],
              'nombreMembres': int.tryParse(result['nombreMembres'].toString()) ?? 0,
              'montant': double.tryParse(result['montant'].toString()) ?? 0,
              'dateCreation': result['dateCreation'],
            }),
          );

          if (response.statusCode == 200) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Tontine modifiée', style: GoogleFonts.roboto()),
                  backgroundColor: Colors.green,
                ),
              );
            }
          }
        } catch (e) {
          debugPrint('Erreur API modification: $e');
        }
      }
    }
  }

  Future<void> _supprimerTontine(int index) async {
    final tontineId = _tontines[index]['id']?.toString() ?? '';

    if (mounted) setState(() => _tontines.removeAt(index));
    await _saveTontines();

    if (tontineId.isNotEmpty) {
      try {
        await http.delete(Uri.parse('$apiUrl/tontines/$tontineId'));
      } catch (e) {
        debugPrint('Erreur API suppression: $e');
      }
    }
  }

  void _allerACreerTontine() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const InscritPage()),
    );
    await _loadTontines();

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Tontine créée avec succès', style: GoogleFonts.roboto()),
          backgroundColor: Colors.green,
        ),
      );
    }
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
              onTap: () {
                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (context) => const AccueilPage()),
                  (route) => false,
                );
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                child: const Icon(Icons.home, color: Colors.black87, size: 24),
              ),
            ),
          ),
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {
                if (_tontines.isNotEmpty) {
                  _afficherMenuPartage(context, _tontines.last['nom'] ?? '');
                }
              },
              borderRadius: BorderRadius.circular(8),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                child: const Icon(Icons.more_vert, color: Colors.black87, size: 24),
              ),
            ),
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
                      _tontines.isNotEmpty ? '${_tontines.length} tontine(s)' : 'Aucune tontine',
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
                icon: Icons.admin_panel_settings,
                title: 'Administrateur',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const Admin()));
                },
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
                icon: Icons.payments,
                title: 'Cotisation',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const CotisationPage()));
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
                        'Solde total',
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
                        _soldeTotal.toStringAsFixed(0),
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
                            final String uniqueKey =
                                'tontine-${tontine['id']?.toString() ?? 'idx-$index'}-${tontine['nom'] ?? ''}';

                            return Dismissible(
                              key: Key(uniqueKey),
                              background: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.blue[600],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.centerLeft,
                                padding: const EdgeInsets.only(left: 20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.edit, color: Colors.white, size: 28),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Modifier',
                                      style: GoogleFonts.roboto(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              secondaryBackground: Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                decoration: BoxDecoration(
                                  color: Colors.red[600],
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 20),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    const Icon(Icons.delete, color: Colors.white, size: 28),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Supprimer',
                                      style: GoogleFonts.roboto(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              confirmDismiss: (direction) async {
                                if (direction == DismissDirection.endToStart) {
                                  bool? confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      title: Text('Supprimer', style: GoogleFonts.roboto(fontWeight: FontWeight.w600)),
                                      content: Text(
                                        'Voulez-vous vraiment supprimer "${tontine['nom'] ?? 'cette tontine'}" ?',
                                        style: GoogleFonts.roboto(),
                                      ),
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
                                } else if (direction == DismissDirection.startToEnd) {
                                  bool? confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                      title: Text('Modifier', style: GoogleFonts.roboto(fontWeight: FontWeight.w600)),
                                      content: Text(
                                        'Voulez-vous modifier "${tontine['nom'] ?? 'cette tontine'}" ?',
                                        style: GoogleFonts.roboto(),
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, false),
                                          child: Text('Annuler', style: GoogleFonts.roboto()),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.pop(context, true),
                                          child: Text('Modifier', style: GoogleFonts.roboto(color: Colors.blue)),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    Future.microtask(() => _modifierElement(index));
                                  }
                                  return false;
                                }
                                return false;
                              },
                              onDismissed: (direction) {
                                if (direction == DismissDirection.endToStart) {
                                  _supprimerTontine(index);
                                }
                              },
                              child: GestureDetector(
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
                                              tontine['nom'] ?? 'Sans nom',
                                              style: GoogleFonts.roboto(
                                                color: Colors.black87,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              '${tontine['nombreMembres'] ?? '0'} membres · ${tontine['dateCreation'] ?? ''}',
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
                                      const Icon(Icons.chevron_right, color: Colors.black54, size: 20),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: ElevatedButton.icon(
                onPressed: _allerACreerTontine,
                icon: const Icon(Icons.add, color: Colors.white),
                label: Text(
                  'Créer une tontine',
                  style: GoogleFonts.roboto(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF222222),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(height: 16),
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