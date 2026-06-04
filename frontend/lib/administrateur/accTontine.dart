import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/administrateur/adminDetailPage.dart'; // ← CORRIGÉ
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/penalite/penalitepage.dart';
import 'package:savtontine1/emprunt/empruntpage.dart';
import 'package:savtontine1/administrateur/inscrit.dart';
import 'package:savtontine1/membres/user.dart';

class AccTontinePage extends StatefulWidget {
  final String role;
  final String nomTontine;
  final String nombreMembres;
  final String montant;
  final String dateCreation;
  final String tontineId;

  const AccTontinePage({
    super.key,
    required this.role,
    this.nomTontine = '',
    this.nombreMembres = '',
    this.montant = '',
    this.dateCreation = '',
    this.tontineId = '',
  });

  @override
  State<AccTontinePage> createState() => _AccTontinePageState();
}

class _AccTontinePageState extends State<AccTontinePage> {
  List<Map<String, dynamic>> _tontines = [];
  File? _profilePhoto;
  double _soldeTotal = 0.0;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _chargerMesTontines();
  }

  Future<void> _chargerMesTontines() async {
    setState(() => _isLoading = true);

    final prefs = await SharedPreferences.getInstance();
    final String? existing = prefs.getString('tontines_list');

    List<Map<String, dynamic>> tontines = [];
    if (existing != null && existing.isNotEmpty) {
      try {
        tontines = (jsonDecode(existing) as List)
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      } catch (e) {
        debugPrint('Erreur lecture tontines_list: $e');
      }
    }

    if (widget.nomTontine.isNotEmpty) {
      final bool existe = tontines.any((t) =>
        t['id'] == widget.tontineId || t['nom'] == widget.nomTontine
      );
      if (!existe) {
        tontines.add({
          'id': widget.tontineId.isNotEmpty ? widget.tontineId : DateTime.now().millisecondsSinceEpoch.toString(),
          'nom': widget.nomTontine,
          'nombreMembres': widget.nombreMembres,
          'montant': widget.montant,
          'dateCreation': widget.dateCreation,
        });
        await prefs.setString('tontines_list', jsonEncode(tontines));
      }
    }

    double solde = 0.0;
    for (var t in tontines) {
      try {
        final m = t['montant'];
        if (m != null && m.toString().isNotEmpty) {
          solde += double.parse(m.toString());
        }
      } catch (_) {}
    }

    setState(() {
      _tontines = tontines;
      _soldeTotal = solde;
      _isLoading = false;
    });
  }

  void _allerAPhotoPage() {}

  void _allerACreerTontine() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const InscritPage()),
    );
  }

  // ✅ CORRIGÉ : passe le Map tontine directement
  void _ouvrirTontine(Map<String, dynamic> tontine) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => AdminDetailPage(
          tontine: tontine,
        ),
      ),
    );
  }

  void _modifierElement(int index) {}
  void _supprimerTontine(int index) async {
    final tontine = _tontines[index];
    setState(() => _tontines.removeAt(index));

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('tontines_list', jsonEncode(_tontines));

    double solde = 0.0;
    for (var t in _tontines) {
      try {
        final m = t['montant'];
        if (m != null && m.toString().isNotEmpty) {
          solde += double.parse(m.toString());
        }
      } catch (_) {}
    }
    setState(() => _soldeTotal = solde);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('"${tontine['nom'] ?? 'Tontine'}" supprimée'),
        backgroundColor: Colors.red,
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.white70),
      title: Text(title, style: GoogleFonts.roboto(color: Colors.white, fontSize: 14)),
      onTap: onTap,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isAdmin = widget.role.toLowerCase() == 'admin' || widget.role.toLowerCase() == 'administrateur';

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
          'MES TONTINES',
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
              if (isAdmin)
                _buildMenuItem(
                  icon: Icons.admin_panel_settings,
                  title: 'Administrateur',
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.push(context, MaterialPageRoute(builder: (context) => Admin()));
                  },
                ),
              _buildMenuItem(
                icon: Icons.people,
                title: 'Membres',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => MembrePage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.payments,
                title: 'Cotisation',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => CotisationPage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.history,
                title: 'Historique',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => HistoriqueCotisationsPage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.warning,
                title: 'Penalite',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => PenalitePage()));
                },
              ),
              _buildMenuItem(
                icon: Icons.money_off,
                title: 'Emprunt',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (context) => EmpruntPage()));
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
                    ? '${_tontines.length} tontine(s) créée(s)'
                    : 'Aucune tontine créée',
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

                            if (!isAdmin) {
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
                              );
                            }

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
            if (isAdmin)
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
}