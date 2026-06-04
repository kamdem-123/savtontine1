import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:savtontine1/historique/historiquepage.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/membres/user.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/penalite/penalitepage.dart';

class EmpruntPage extends StatefulWidget {
  const EmpruntPage({Key? key}) : super(key: key);

  @override
  State<EmpruntPage> createState() => _EmpruntPageState();
}

class _EmpruntPageState extends State<EmpruntPage> {
  String? selectedMember;
  final TextEditingController _dateDebutController = TextEditingController();
  final TextEditingController _dateFinController = TextEditingController();
  final TextEditingController _dateEmpruntController = TextEditingController();
  final TextEditingController _montantController = TextEditingController();

  // Couleur du drawer
  final Color drawerColor = const Color(0xFF5A5A7A);

  // Liste des membres avec statut dette
  final List<Map<String, dynamic>> membres = [
    {'nom': 'jean pierre', 'id': 1, 'aDette': false},
    {'nom': 'sophie ducant', 'id': 2, 'aDette': true},
    {'nom': 'anna ty', 'id': 3, 'aDette': false},
  ];

  // Liste des emprunts enregistrés
  final List<Map<String, dynamic>> emprunts = [
    {
      'nom': 'Sophie Ducant',
      'dateDebut': '01/03/2026',
      'dateFin': '01/04/2026',
      'dateEmprunt': '10/03/2026',
      'montant': '50000',
      'montantCotise': '0',
      'statut': 'Non payer',
      'imageUrl': 'https://i.pravatar.cc/150?img=2',
    },
  ];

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

  void _ajouterEmprunt() {
    if (selectedMember != null && _montantController.text.isNotEmpty) {
      final membre = membres.firstWhere((m) => m['nom'] == selectedMember);

      setState(() {
        emprunts.add({
          'nom': selectedMember!,
          'dateDebut': _dateDebutController.text.isNotEmpty
              ? _dateDebutController.text
              : DateFormat('dd/MM/yyyy').format(DateTime.now()),
          'dateFin': _dateFinController.text,
          'dateEmprunt': _dateEmpruntController.text,
          'montant': _montantController.text,
          'montantCotise': '0',
          'statut': 'Non payer',
          'imageUrl': 'https://i.pravatar.cc/150?img=${emprunts.length + 1}',
        });
      });

      // Message si le membre a une dette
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
            content: Text('Emprunt ajouté pour $selectedMember'),
            backgroundColor: Colors.green,
          ),
        );
      }

      _montantController.clear();
      _dateDebutController.clear();
      _dateFinController.clear();
      _dateEmpruntController.clear();
      selectedMember = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    // Vérifier si le membre sélectionné a une dette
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
        // NAVBAR AVEC BUILDER POUR DRAWER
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
              'Emprunt',
              style: GoogleFonts.roboto(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundImage: const NetworkImage('https://i.pravatar.cc/150?img=5'),
              onBackgroundImageError: (_, __) {},
              child: const Icon(Icons.person, size: 18, color: Colors.white),
            ),
          ),
        ],
      ),
      // DRAWER AJOUTÉ ICI
      drawer: Drawer(
        child: Container(
          color: drawerColor,
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              // Header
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
                      'Emprunt',
                      style: GoogleFonts.roboto(
                        color: Colors.white.withOpacity(0.9),
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),

              // Menu items avec navigation complète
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
                    MaterialPageRoute(
                      builder: (context) => const HistoriqueCotisationsPage(),
                    ),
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
                    MaterialPageRoute(
                      builder: (context) => const PenalitePage(),
                    ),
                  );
                },
              ),

              _buildMenuItem(
                icon: Icons.money_off,
                title: 'Emprunt',
                onTap: () => Navigator.pop(context), // Déjà sur cette page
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 20),

              // Dropdown membre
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
                      'jean pierre',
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

              // Message si le membre a une dette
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
                          'Ce membre a une dette en cours ! Veuillez vérifier ses emprunts précédents.',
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

              // Date de début de l'emprunt
              Text(
                'Date de début de l\'emprunt',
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

              // Date de fin de l'emprunt
              Text(
                'Date de fin de l\'emprunt',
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

              // Date d'emprunt (remboursement)
              Text(
                'Date d\'emprunt',
                style: GoogleFonts.roboto(
                  color: Colors.black87,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _dateEmpruntController,
                readOnly: true,
                onTap: () => _selectDate(context, _dateEmpruntController),
                decoration: InputDecoration(
                  hintText: 'Entrez votre date de naissance',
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

              // Montant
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

              // Bouton Ajouter
              Center(
                child: SizedBox(
                  width: 150,
                  child: ElevatedButton(
                    onPressed: _ajouterEmprunt,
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

              // Liste des emprunts
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: emprunts.length,
                itemBuilder: (context, index) {
                  final emprunt = emprunts[index];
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
                            emprunt['imageUrl'],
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
                                emprunt['nom'],
                                style: GoogleFonts.roboto(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${emprunt['dateDebut']} - ${emprunt['dateFin']}',
                                style: GoogleFonts.roboto(
                                  fontSize: 11,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Montant cotisé : ${emprunt['montantCotise']} f',
                                style: GoogleFonts.roboto(
                                  fontSize: 12,
                                  color: Colors.grey[700],
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Colors.red[400],
                              size: 20,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              emprunt['statut'],
                              style: GoogleFonts.roboto(
                                color: Colors.red[600],
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 20),

              // Bouton Confirmer
              Center(
                child: SizedBox(
                  width: 200,
                  child: ElevatedButton(
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Emprunts confirmés'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    },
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

  // Méthode _buildMenuItem ajoutée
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
  void dispose() {
    _dateDebutController.dispose();
    _dateFinController.dispose();
    _dateEmpruntController.dispose();
    _montantController.dispose();
    super.dispose();
  }
}