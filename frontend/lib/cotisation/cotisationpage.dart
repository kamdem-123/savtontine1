import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savtontine1/config.dart';
import '../historique/historiquepage.dart';
import '../administrateur/accTontine.dart';
import '../administrateur/admin.dart';
import '../membres/user.dart';
import 'package:savtontine1/administrateur/accTontine.dart';

class CotisationPage extends StatefulWidget {
  final int? tontineId;
  const CotisationPage({Key? key, this.tontineId}) : super(key: key);

  @override
  State<CotisationPage> createState() => _CotisationPageState();
}

class _CotisationPageState extends State<CotisationPage> {
  static const String baseUrl = AppConfig.rawBaseUrl;

  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _montantController = TextEditingController();
  final TextEditingController _nextCotisationController = TextEditingController();

  List<dynamic> _membres = [];
  List<Map<String, dynamic>> _cotisations = [];
  Map<String, dynamic>? _selectedMembre;

  bool _isLoading = true;
  bool _isSaving = false;
  String _currentPeriode = 'Avril 2026 - Cycle 3';
  String _nextCotisationDate = '10 mai 2026';

  final Color drawerColor = const Color(0xFF5A5A7A);

  @override
  void initState() {
    super.initState();
    _chargerMembres();
  }

  @override
  void dispose() {
    _dateController.dispose();
    _montantController.dispose();
    _nextCotisationController.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════
  // RÉCUPÉRER LE tontine_id DEPUIS SharedPreferences
  // ═══════════════════════════════════════════════════
  Future<int> _getTontineId() async {
    if (widget.tontineId != null) return widget.tontineId!;

    final prefs = await SharedPreferences.getInstance();
    final tontineIdStr = prefs.getString('tontine_id') ?? '';
    return tontineIdStr.isNotEmpty ? int.parse(tontineIdStr) : 1;
  }

  // ═══════════════════════════════════════════════════
  // CHARGER LES MEMBRES (CORRIGÉ)
  // ═══════════════════════════════════════════════════
  Future<void> _chargerMembres() async {
    setState(() => _isLoading = true);
    try {
      final tontineId = await _getTontineId();

      final response = await http.get(
        Uri.parse('$baseUrl/api/tontines/$tontineId/membres'),
        headers: {'Content-Type': 'application/json'},
      );

      // LOGS INDISPENSABLES POUR DÉBOGUER
      debugPrint('📡 STATUS CODE: ${response.statusCode}');
      debugPrint('📡 RESPONSE BODY: ${response.body}');

      if (response.statusCode == 200) {
        final decoded = jsonDecode(response.body);
        List<dynamic> data = [];

        // 🔧 Gère les différents formats de réponse API
        if (decoded is List) {
          // Format: [ { "id": 1, "prenom": "...", "nom": "..." } ]
          data = decoded;
        } else if (decoded is Map<String, dynamic>) {
          // Format: { "data": [...] } ou { "membres": [...] } ou { "results": [...] }
          data = decoded['data'] ?? decoded['membres'] ?? decoded['results'] ?? [];
        }

        // 🔧 Filtre les membres invalides (sans prenom ni nom)
        final List<dynamic> membresValides = data.where((m) {
          return m is Map<String, dynamic> && (m['prenom'] != null || m['nom'] != null);
        }).toList();

        debugPrint('✅ MEMBRES VALIDES: ${membresValides.length}');
        for (var m in membresValides) {
          debugPrint('   → ${m['prenom']} ${m['nom']} (ID: ${m['membre_id'] ?? m['id']})');
        }

        setState(() {
          _membres = membresValides;
          // 🔧 Si le membre sélectionné n'est plus dans la liste, on le désélectionne
          if (_selectedMembre != null) {
            final stillExists = _membres.any((m) =>
              (m['membre_id'] ?? m['id']) == (_selectedMembre!['membre_id'] ?? _selectedMembre!['id'])
            );
            if (!stillExists) _selectedMembre = null;
          }
          _isLoading = false;
        });

        if (_membres.isEmpty) {
          _showSnackBar('Aucun membre trouvé pour cette tontine', Colors.orange);
        }
      } else {
        throw Exception('Erreur serveur ${response.statusCode}: ${response.body}');
      }
    } catch (e, stackTrace) {
      debugPrint('❌ ERREUR CHARGEMENT MEMBRES: $e');
      debugPrint('❌ STACKTRACE: $stackTrace');
      setState(() {
        _isLoading = false;
        _membres = [];
      });
      _showSnackBar('Erreur chargement membres: $e', Colors.red);
    }
  }

  // ═══════════════════════════════════════════════════
  // AJOUTER COTISATION
  // ═══════════════════════════════════════════════════
  Future<void> _ajouterCotisation() async {
    if (_selectedMembre == null) {
      _showSnackBar('Veuillez sélectionner un membre', Colors.orange);
      return;
    }
    if (_montantController.text.isEmpty) {
      _showSnackBar('Veuillez entrer un montant', Colors.orange);
      return;
    }

    setState(() => _isSaving = true);

    try {
      final montant = double.parse(_montantController.text.trim());
      final datePaiement = _dateController.text.isNotEmpty
          ? _dateController.text
          : DateFormat('dd/MM/yyyy').format(DateTime.now());

      final tontineId = await _getTontineId();
      final membreId = _selectedMembre!['membre_id'] ?? _selectedMembre!['id'];

      final response = await http.post(
        Uri.parse('$baseUrl/api/cotisations'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'membreId': membreId,
          'tontineId': tontineId,
          'montant': montant,
          'periode': _currentPeriode,
        }),
      );

      if (response.statusCode == 201) {
        setState(() {
          _cotisations.add({
            'id': DateTime.now().millisecondsSinceEpoch,
            'nom': '${_selectedMembre!['prenom'] ?? ''} ${_selectedMembre!['nom'] ?? ''}'.trim(),
            'montant': '${montant.toInt()}f',
            'date': datePaiement,
            'periode': _currentPeriode,
            'membre_id': membreId,
          });
          _selectedMembre = null;
          _montantController.clear();
          _dateController.clear();
        });
        _showSnackBar('Cotisation ajoutée pour $_currentPeriode', Colors.green);
      } else {
        throw Exception('Erreur serveur: ${response.body}');
      }
    } catch (e) {
      _showSnackBar('Erreur: $e', Colors.red);
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Future<void> _supprimerCotisation(int index) async {
    final cotisation = _cotisations[index];
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Supprimer ?'),
        content: Text('Supprimer la cotisation de ${cotisation['nom']} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      setState(() => _cotisations.removeAt(index));
      _showSnackBar('Cotisation supprimée', Colors.orange);
    }
  }

  Future<void> _modifierCotisation(int index) async {
    final cotisation = _cotisations[index];
    final controller = TextEditingController(
      text: cotisation['montant'].toString().replaceAll('f', ''),
    );

    final result = await showDialog<Map<String, dynamic>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Modifier - ${cotisation['nom']}'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Montant',
            suffixText: 'f',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, {'montant': controller.text}),
            child: const Text('Modifier'),
          ),
        ],
      ),
    );

    if (result != null && result['montant'] != null) {
      setState(() {
        _cotisations[index]['montant'] = '${result['montant']}f';
      });
      _showSnackBar('Cotisation modifiée', Colors.blue);
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2027),
    );
    if (picked != null) {
      setState(() => _dateController.text = DateFormat('dd/MM/yyyy').format(picked));
    }
  }

  Future<void> _selectNextCotisationDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime(2028),
      helpText: 'Sélectionner la prochaine cotisation',
      cancelText: 'Annuler',
      confirmText: 'Confirmer',
    );
    if (picked != null) {
      setState(() {
        _nextCotisationController.text = DateFormat('dd/MM/yyyy').format(picked);
        _nextCotisationDate = _nextCotisationController.text;
      });
    }
  }

  String _calculateReminderDate() {
    if (_nextCotisationController.text.isEmpty) return '';
    try {
      final date = DateFormat('dd/MM/yyyy').parse(_nextCotisationController.text);
      return DateFormat('dd/MM/yyyy').format(date.subtract(const Duration(days: 2)));
    } catch (e) {
      return '';
    }
  }

  void _confirmerEtEnvoyerHistorique() {
    if (_cotisations.isEmpty) {
      _showSnackBar('Aucune cotisation à confirmer', Colors.orange);
      return;
    }

    final records = _cotisations.asMap().entries.map((entry) {
      final c = entry.value;
      return CotisationRecord(
        nom: c['nom'],
        date: c['date'],
        montant: c['montant'],
        isPaid: true,
        periode: c['periode'] ?? _currentPeriode,
        imageUrl: 'https://i.pravatar.cc/150?img=${entry.key + 1}',
      );
    }).toList();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => HistoriqueCotisationsPage(newRecords: records),
      ),
    );
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: color),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(),
      drawer: _buildDrawer(),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 20),

            Center(
              child: Text(
                'Sélectionner le membre',
                style: GoogleFonts.roboto(
                  color: Colors.black87,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // 🔧 DROPDOWN CORRIGÉ AVEC SÉCURITÉ ANTI-NULL
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<Map<String, dynamic>>(
                  isExpanded: true,
                  value: _selectedMembre,
                  hint: Text(
                    _membres.isEmpty ? 'Aucun membre disponible' : 'Choisir un membre',
                    style: GoogleFonts.roboto(color: Colors.grey[600]),
                  ),
                  // 🔧 Sécurise chaque item contre les valeurs null
                  items: _membres.map<DropdownMenuItem<Map<String, dynamic>>>((membre) {
                    final String prenom = membre['prenom']?.toString() ?? '';
                    final String nom = membre['nom']?.toString() ?? '';
                    final String displayName = '$prenom $nom'.trim().isEmpty
                        ? 'Membre #${membre['membre_id'] ?? membre['id'] ?? '?'}'
                        : '$prenom $nom';

                    return DropdownMenuItem<Map<String, dynamic>>(
                      value: membre,
                      child: Text(
                        displayName,
                        style: GoogleFonts.roboto(),
                        overflow: TextOverflow.ellipsis,
                      ),
                    );
                  }).toList(),
                  onChanged: _membres.isEmpty
                      ? null
                      : (Map<String, dynamic>? value) {
                          setState(() => _selectedMembre = value);
                        },
                ),
              ),
            ),
            const SizedBox(height: 16),

            Text(
              'Date de paiement',
              style: GoogleFonts.roboto(
                color: Colors.black87,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _dateController,
              readOnly: true,
              onTap: () => _selectDate(context),
              decoration: InputDecoration(
                hintText: 'Sélectionner la date',
                hintStyle: GoogleFonts.roboto(color: Colors.grey[500], fontSize: 13),
                filled: true,
                fillColor: Colors.grey[100],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
                suffixIcon: Icon(Icons.calendar_today, color: Colors.grey[600], size: 20),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              ),
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Text(
                  'Montant :',
                  style: GoogleFonts.roboto(
                    color: Colors.black87,
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _montantController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: 'montant',
                      hintStyle: GoogleFonts.roboto(color: Colors.grey[500], fontSize: 13),
                      filled: true,
                      fillColor: Colors.grey[100],
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.orange[50],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange[200]!),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(Icons.notifications_active, color: Colors.orange[700], size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Prochaine cotisation',
                              style: GoogleFonts.roboto(
                                color: Colors.orange[700],
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Définir la date pour notifier les membres',
                              style: GoogleFonts.roboto(color: Colors.orange[600], fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _nextCotisationController,
                    readOnly: true,
                    onTap: () => _selectNextCotisationDate(context),
                    decoration: InputDecoration(
                      hintText: 'Choisir la date de prochaine cotisation',
                      hintStyle: GoogleFonts.roboto(color: Colors.grey[600], fontSize: 14),
                      filled: true,
                      fillColor: Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.orange[300]!),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.orange[300]!),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(color: Colors.orange[600]!, width: 2),
                      ),
                      suffixIcon: Icon(Icons.calendar_today, color: Colors.orange[600]),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    ),
                  ),
                  if (_nextCotisationController.text.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.blue[50],
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.blue[200]!),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue[600], size: 20),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Les membres seront notifiés 2 jours avant (${_calculateReminderDate()})',
                              style: GoogleFonts.roboto(color: Colors.blue[700], fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _selectedMembre = null;
                        _dateController.clear();
                        _montantController.clear();
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.grey[300],
                      foregroundColor: Colors.black87,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: Text('Annuler', style: GoogleFonts.roboto(fontWeight: FontWeight.w500)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _isSaving ? null : _ajouterCotisation,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                          )
                        : Text('Ajouter', style: GoogleFonts.roboto(fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            if (_cotisations.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'Aucune cotisation ajoutée',
                    style: GoogleFonts.roboto(color: Colors.grey[500]),
                  ),
                ),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _cotisations.length,
                itemBuilder: (context, index) {
                  final cotisation = _cotisations[index];
                  final isEven = index % 2 == 0;

                  return Dismissible(
                    key: Key(cotisation['id'].toString()),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      decoration: BoxDecoration(
                        color: Colors.red[400],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    confirmDismiss: (_) async {
                      return await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('Supprimer ?'),
                          content: Text('Supprimer la cotisation de ${cotisation['nom']} ?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Annuler'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context, true),
                              style: TextButton.styleFrom(foregroundColor: Colors.red),
                              child: const Text('Supprimer'),
                            ),
                          ],
                        ),
                      );
                    },
                    onDismissed: (_) => _supprimerCotisation(index),
                    child: GestureDetector(
                      onLongPress: () => _modifierCotisation(index),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isEven ? Colors.blue[100] : Colors.blue[200],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    cotisation['nom'],
                                    style: GoogleFonts.roboto(
                                      color: Colors.black87,
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    cotisation['date'],
                                    style: GoogleFonts.roboto(color: Colors.grey[700], fontSize: 12),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cotisation['periode'],
                                    style: GoogleFonts.roboto(
                                      color: Colors.blue[800],
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              children: [
                                Text(
                                  cotisation['montant'],
                                  style: GoogleFonts.roboto(
                                    color: Colors.black87,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(Icons.edit, color: Colors.blue[800]!.withOpacity(0.5), size: 16),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 20),

            Center(
              child: ElevatedButton(
                onPressed: _confirmerEtEnvoyerHistorique,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue[600],
                  foregroundColor: Colors.white,
                  minimumSize: const Size(200, 45),
                  elevation: 0,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                ),
                child: Text(
                  'Confirmer',
                  style: GoogleFonts.roboto(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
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
            hoverColor: Colors.grey.withOpacity(0.15),
            highlightColor: Colors.grey.withOpacity(0.2),
            child: Container(
              width: 40,
              height: 40,
              margin: const EdgeInsets.all(4),
              child: const Icon(Icons.menu, color: Colors.black87, size: 24),
            ),
          ),
        ),
      ),
      title: Column(
        children: [
          Text(
            'TONTINE',
            style: GoogleFonts.roboto(
              color: Colors.black87,
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.0,
            ),
          ),
          Text(
            'Cotisation Tontine',
            style: GoogleFonts.roboto(color: Colors.grey[600], fontSize: 12),
          ),
        ],
      ),
    );
  }

  Drawer _buildDrawer() {
    return Drawer(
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
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: Colors.white,
                        child: Icon(Icons.account_balance, size: 30, color: Colors.amber[700]),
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
                    'Cotisation',
                    style: GoogleFonts.roboto(color: Colors.white.withOpacity(0.9), fontSize: 14),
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
                    builder: (context) => const AccTontinePage(
                      nomTontine: 'Ma Tontine',
                      nombreMembres: '10',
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
              onTap: () => Navigator.pop(context),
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