import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/emprunt/empruntpage.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/inscription/photo.dart';
import 'package:savtontine1/membres/user.dart';
import 'package:savtontine1/tiragedirect/tiragepage.dart';
import 'package:savtontine1/penalite/penalitemembrepage.dart';

class PenalitePage extends StatefulWidget {
  const PenalitePage({Key? key}) : super(key: key);

  @override
  State<PenalitePage> createState() => _PenalitePageState();
}

class _PenalitePageState extends State<PenalitePage> {
  File? _profilePhoto;
  final Color drawerColor = const Color(0xFF5A5A7A);

  String? selectedMember;
  final TextEditingController _dateDebutController = TextEditingController();
  final TextEditingController _dateFinController = TextEditingController();
  final TextEditingController _dateRemboursementController = TextEditingController();
  final TextEditingController _montantController = TextEditingController();

  final List<Map<String, dynamic>> membres = [
    {'nom': 'jean pierre', 'id': 1, 'aDette': true},
    {'nom': 'sophie ducant', 'id': 2, 'aDette': false},
    {'nom': 'anna ty', 'id': 3, 'aDette': true},
  ];

  final List<Map<String, dynamic>> penalites = [
    {
      'nom': 'Sophie Ducant',
      'dateDebut': '01/03/2026',
      'dateFin': '10/03/2026',
      'dateRemboursement': '15/03/2026',
      'montant': '5000',
      'statut': 'en attente',
      'imageUrl': 'https://i.pravatar.cc/150?img=1',
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadProfilePhoto();
  }

  Future<void> _loadProfilePhoto() async {
    final prefs = await SharedPreferences.getInstance();
    final path = prefs.getString('profile_photo_path');
    if (path != null && File(path).existsSync()) {
      setState(() {
        _profilePhoto = File(path);
      });
    }
  }

  Future<void> _allerAPhotoPage() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const PhotoPage()),
    );
    await _loadProfilePhoto();
  }

  Future<void> _selectDate(BuildContext context, TextEditingController controller) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2024),
      lastDate: DateTime(2027),
    );
    if (picked != null) {
      setState(() {
        controller.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  void _ajouterPenalite() {
    if (selectedMember != null && _montantController.text.isNotEmpty) {
      final membre = membres.firstWhere((m) => m['nom'] == selectedMember);

      setState(() {
        penalites.add({
          'nom': selectedMember!,
          'dateDebut': _dateDebutController.text.isNotEmpty
              ? _dateDebutController.text
              : DateFormat('dd/MM/yyyy').format(DateTime.now()),
          'dateFin': _dateFinController.text,
          'dateRemboursement': _dateRemboursementController.text,
          'montant': _montantController.text,
          'statut': 'en attente',
          'imageUrl': 'https://i.pravatar.cc/150?img=${penalites.length + 1}',
        });
      });

      if (membre['aDette'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '⚠️ Attention : $selectedMember a une dette en cours !',
              style: GoogleFonts.roboto(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Colors.orange[700],
            duration: const Duration(seconds: 3),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Pénalité ajoutée pour $selectedMember'),
            backgroundColor: Colors.green,
          ),
        );
      }

      _montantController.clear();
      _dateDebutController.clear();
      _dateFinController.clear();
      _dateRemboursementController.clear();
      selectedMember = null;
    }
  }

  void _confirmerPenalites() {
    if (penalites.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Aucune pénalité à confirmer'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${penalites.length} pénalité(s) confirmée(s)'),
        backgroundColor: Colors.green,
      ),
    );
  }

  // Méthode pour construire les items du menu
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

  @override
  Widget build(BuildContext context) {
    final membreSelectionne = membres.firstWhere(
          (m) => m['nom'] == selectedMember,
      orElse: () => {'aDette': false},
    );
    final aUneDette = membreSelectionne['aDette'] == true;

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
              'Pénalité',
              style: GoogleFonts.roboto(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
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
                      'Pénalité',
                      style: GoogleFonts.roboto(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
              // ✅ Tous les menus sauf Paramètre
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
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const Admin()),
                  );
                },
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
                title: 'Pénalité',
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PenaliteListePage()),
                  );
                },// Déjà sur cette page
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
              // ❌ Paramètre EXCLU comme demandé
            ],
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(25),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    isExpanded: true,
                    value: selectedMember,
                    hint: Text(
                      'Sélectionner un membre',
                      style: GoogleFonts.roboto(color: Colors.grey[600]),
                    ),
                    items: membres.map((membre) {
                      return DropdownMenuItem<String>(
                        value: membre['nom'],
                        child: Row(
                          children: [
                            Text(
                              membre['nom'],
                              style: GoogleFonts.roboto(),
                            ),
                            if (membre['aDette'] == true) ...[
                              const SizedBox(width: 8),
                              Icon(Icons.warning, color: Colors.red[400], size: 16),
                            ],
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (value) {
                      setState(() {
                        selectedMember = value;
                      });
                    },
                  ),
                ),
              ),
              const SizedBox(height: 20),

              if (aUneDette) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red[700], size: 24),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Ce membre a une dette en cours ! Veuillez vérifier ses paiements précédents.',
                          style: GoogleFonts.roboto(
                            color: Colors.red[700],
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],

              Text(
                'Date de début de la pénalité',
                style: GoogleFonts.roboto(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _dateDebutController,
                readOnly: true,
                onTap: () => _selectDate(context, _dateDebutController),
                decoration: InputDecoration(
                  hintText: 'Entrez la date de début',
                  hintStyle: GoogleFonts.roboto(
                    color: Colors.grey[500],
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: Icon(Icons.calendar_today,
                      color: Colors.grey[600], size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Date de fin de la pénalité',
                style: GoogleFonts.roboto(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _dateFinController,
                readOnly: true,
                onTap: () => _selectDate(context, _dateFinController),
                decoration: InputDecoration(
                  hintText: 'Entrez la date de fin',
                  hintStyle: GoogleFonts.roboto(
                    color: Colors.grey[500],
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: Icon(Icons.calendar_today,
                      color: Colors.grey[600], size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Date de remboursement',
                style: GoogleFonts.roboto(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _dateRemboursementController,
                readOnly: true,
                onTap: () => _selectDate(context, _dateRemboursementController),
                decoration: InputDecoration(
                  hintText: 'Entrez votre date de remboursement',
                  hintStyle: GoogleFonts.roboto(
                    color: Colors.grey[500],
                    fontSize: 13,
                  ),
                  filled: true,
                  fillColor: Colors.grey[100],
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide.none,
                  ),
                  suffixIcon: Icon(Icons.calendar_today_outlined,
                      color: Colors.grey[600], size: 20),
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                ),
              ),
              const SizedBox(height: 20),

              Row(
                children: [
                  Text(
                    'Montant :',
                    style: GoogleFonts.roboto(
                      color: Colors.black87,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      controller: _montantController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'montant',
                        hintStyle: GoogleFonts.roboto(
                          color: Colors.grey[500],
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor: Colors.grey[100],
                        border: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.grey[400]!),
                        ),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.grey[400]!),
                        ),
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Colors.blue[600]!),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              Center(
                child: SizedBox(
                  width: 150,
                  child: ElevatedButton(
                    onPressed: _ajouterPenalite,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(
                      'ajouter',
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red[100],
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.red[300]!),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline,
                        color: Colors.red[800], size: 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'les membres pénalisés doivent etre en regle avant la prochaine reunion',
                        style: GoogleFonts.roboto(
                          color: Colors.red[900],
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),

              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: penalites.length,
                itemBuilder: (context, index) {
                  final penalite = penalites[index];
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            penalite['imageUrl'],
                            width: 50,
                            height: 50,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) =>
                                Container(
                                  width: 50,
                                  height: 50,
                                  color: Colors.grey[400],
                                  child: const Icon(Icons.person),
                                ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                penalite['nom'],
                                style: GoogleFonts.roboto(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${penalite['dateDebut']} - ${penalite['dateFin']}',
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Montant : ${penalite['montant']} f',
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          penalite['statut'],
                          style: GoogleFonts.roboto(
                            color: Colors.red[600],
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              Center(
                child: SizedBox(
                  width: 200,
                  child: ElevatedButton(
                    onPressed: _confirmerPenalites,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue[600],
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                    ),
                    child: Text(
                      'confirmer',
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _dateDebutController.dispose();
    _dateFinController.dispose();
    _dateRemboursementController.dispose();
    _montantController.dispose();
    super.dispose();
  }
}