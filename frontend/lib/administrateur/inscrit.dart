import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/administrateur/accueil.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:savtontine1/config.dart';

class InscritPage extends StatefulWidget {
  final String? nomTontineInitial;
  final String? nombreMembresInitial;
  final String? montantInitial;
  final String? dateCreationInitiale;
  final String? tontineIdInitial;

  const InscritPage({
    super.key,
    this.nomTontineInitial,
    this.nombreMembresInitial,
    this.montantInitial,
    this.dateCreationInitiale,
    this.tontineIdInitial,
  });

  @override
  State<InscritPage> createState() => _InscritPageState();

}

class _InscritPageState extends State<InscritPage> {
  final FlutterSecureStorage storage = FlutterSecureStorage();
  final _formKey = GlobalKey<FormState>();
  final _nomController = TextEditingController();
  final _membreController = TextEditingController();
  final _montantController = TextEditingController();
  final _creationController = TextEditingController();
  bool _isLoading = false;

   Future<void> getToken() async {
      String? token = await storage.read(key: 'auth_token');
      print("Token récupéré: $token");
    }

  final String apiUrl = AppConfig.baseUrl;

  bool get _estModeModification => widget.nomTontineInitial != null;

  @override
  void initState() {
    super.initState();
    if (_estModeModification) {
      _nomController.text = widget.nomTontineInitial!;
      _membreController.text = widget.nombreMembresInitial ?? '';
      _montantController.text = widget.montantInitial ?? '';
      _creationController.text = widget.dateCreationInitiale ?? '';
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _membreController.dispose();
    _montantController.dispose();
    _creationController.dispose();
    super.dispose();
  }

  Future<void> _confirmer() async {
    if (!_formKey.currentState!.validate()) return;

    if (mounted) setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final userEmail = prefs.getString('user_email');
      final userId = prefs.getString('user_id');

      if (userEmail == null) {
        if (mounted) _showError('Veuillez vous reconnecter');
        return;
      }

      // Récupérer le token avant l'appel API
      String? token = await storage.read(key: 'auth_token');

      final response = await http.post(
        Uri.parse('$apiUrl/tontines'),
        headers: {
          'Content-Type': 'application/json',
          // Ajout du token dans l'entête Authorization
          if (token != null) 'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'nom': _nomController.text.trim(),
          'nombreMembres': int.parse(_membreController.text),
          'montant': double.parse(_montantController.text),
          'dateCreation': _creationController.text,
          'userEmail': userEmail,
          'userId': userId,
        }),
      );


      // PARSING DÉFENSIF
      dynamic data;
      try {
        if (response.body.isNotEmpty) {
          data = jsonDecode(response.body);
        } else {
          data = {};
        }
      } catch (e) {
        if (mounted) _showError('Réponse serveur invalide');
        return;
      }

      if (response.statusCode == 201) {
        final tontineId = (data is Map && data.containsKey('tontineId'))
            ? data['tontineId']?.toString() ?? ''
            : '';

        final tontineData = {
          'id': tontineId.isNotEmpty
              ? tontineId
              : DateTime.now().millisecondsSinceEpoch.toString(),
          'nom': _nomController.text.trim(),
          'nombreMembres': _membreController.text,
          'montant': _montantController.text,
          'dateCreation': _creationController.text,
          'role': 'Administrateur', // ← AJOUTÉ
        };

        // SAUVEGARDE DANS LA LISTE tontines_list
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
        tontines.add(tontineData);
        await prefs.setString('tontines_list', jsonEncode(tontines));

        // ✅ AJOUTE CES 2 LIGNES ICI ====================================
        await prefs.setString('tontine_id', tontineId.isNotEmpty ? tontineId : tontineData['id']!);
        await prefs.setString('tontine_nom', tontineData['nom']!);
        // ================================================================

        // NAVIGATION EXPLICITE VERS AccTontinePage
        if (mounted) {

          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
              builder: (_) => AccTontinePage(
                tontineId: tontineData['id']!,      // ← CORRIGÉ ('id' et non 'tontineId')
                nomTontine: tontineData['nom']!,
                nombreMembres: tontineData['nombreMembres']!,
                montant: tontineData['montant']!,
                dateCreation: tontineData['dateCreation']!,
                role: tontineData['role']!,          // ← CORRIGÉ (ajouté dans le Map ci-dessus)
              ),
            ),
            (route) => route.isFirst,
          );
        }
      } else {
        final msg = (data is Map && data.containsKey('message'))
            ? data['message']
            : 'Erreur ${response.statusCode}';
        if (mounted) _showError(msg.toString());
      }
    } catch (e) {
      if (mounted) _showError('Erreur connexion: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _annuler() {
    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const AccueilPage()),
        (route) => false,
      );
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(
          _estModeModification ? 'Modifier la tontine' : 'Créer une tontine',
          style: const TextStyle(color: Colors.black87, fontSize: 16),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        foregroundColor: Colors.black87,
        toolbarHeight: 48,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  const Text(
                    'Bienvenus sur',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text(
                        'SAVTONTINE',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.black87,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.groups, color: Colors.grey[600], size: 18),
                      const SizedBox(width: 2),
                      Icon(Icons.account_balance_wallet,
                          color: Colors.amber[700], size: 18),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _estModeModification
                        ? 'modifiez les champs souhaités'
                        : 'veillez remplir le champ',
                    style: const TextStyle(fontSize: 12, color: Colors.black54),
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    controller: _nomController,
                    hintText: 'NomTontine',
                    icon: Icons.edit,
                    iconColor: Colors.amber[600]!,
                  ),
                  const SizedBox(height: 10),
                  _buildTextField(
                    controller: _membreController,
                    hintText: 'Membre',
                    icon: Icons.people,
                    iconColor: Colors.amber[600]!,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildTextField(
                    controller: _montantController,
                    hintText: 'Montant',
                    icon: Icons.payments,
                    iconColor: Colors.amber[600]!,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                  ),
                  const SizedBox(height: 10),
                  _buildTextField(
                    controller: _creationController,
                    hintText: 'creation',
                    icon: Icons.calendar_today,
                    iconColor: Colors.amber[600]!,
                    readOnly: true,
                    onTap: () async {
                      final DateTime? picked = await showDatePicker(
                        context: context,
                        initialDate: DateTime.now(),
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2030),
                      );
                      if (picked != null && mounted) {
                        setState(() {
                          _creationController.text =
                              '${picked.day}/${picked.month}/${picked.year}';
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _annuler,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.teal[200],
                            foregroundColor: Colors.black87,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: const Text(
                            'Annuler',
                            style: TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w600),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _confirmer,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.blue[600],
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                            elevation: 0,
                          ),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _estModeModification
                                      ? 'Enregistrer'
                                      : 'confirmer',
                                  style: const TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600),
                                ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    required IconData icon,
    required Color iconColor,
    TextInputType keyboardType = TextInputType.text,
    bool readOnly = false,
    VoidCallback? onTap,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return Container(
      height: 44,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(20),
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        readOnly: readOnly,
        onTap: onTap,
        inputFormatters: inputFormatters,
        style: const TextStyle(fontSize: 14),
        validator: (value) {
          if (value == null || value.isEmpty) return 'Requis';
          return null;
        },
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: TextStyle(color: Colors.grey[600], fontSize: 13),
          prefixIcon: Icon(icon, color: iconColor, size: 18),
          border: InputBorder.none,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          errorStyle: const TextStyle(fontSize: 10),
        ),
      ),
    );
  }
}