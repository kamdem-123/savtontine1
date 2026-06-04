import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:savtontine1/administrateur/accTontine.dart';
import 'package:savtontine1/administrateur/admin.dart';
import 'package:savtontine1/cotisation/cotisationpage.dart';
import 'package:savtontine1/membres/user.dart';

// Modèle de données pour l'historique
class CotisationRecord {
  final String nom;
  final String date;
  final String montant;
  final bool isPaid;
  final String periode;
  final String? imageUrl;

  CotisationRecord({
    required this.nom,
    required this.date,
    required this.montant,
    required this.isPaid,
    required this.periode,
    this.imageUrl,
  });
}

class HistoriqueCotisationsPage extends StatefulWidget {
  final List<CotisationRecord>? newRecords;
  final int? totalMembres;
  final double? montantCotisation;
  final String? tontineNom;

  const HistoriqueCotisationsPage({
    Key? key,
    this.newRecords,
    this.totalMembres,
    this.montantCotisation,
    this.tontineNom,
  }) : super(key: key);

  @override
  State<HistoriqueCotisationsPage> createState() => _HistoriqueCotisationsPageState();
}

class _HistoriqueCotisationsPageState extends State<HistoriqueCotisationsPage> {
  List<CotisationRecord> historique = [];
  double totalCotise = 0;
  double totalAttendu = 0;
  int membresCotises = 0;
  int totalMembres = 12;
  String tontineNom = 'Historique';

  final Color drawerColor = const Color(0xFF5A5A7A);

  @override
  void initState() {
    super.initState();
    _loadHistorique();
  }

  void _loadHistorique() {
    List<CotisationRecord> existing = [];
    if (widget.newRecords != null) {
      existing.addAll(widget.newRecords!);
    }
    setState(() {
      historique = existing;
      totalMembres = widget.totalMembres ?? totalMembres;
      tontineNom = widget.tontineNom ?? 'Historique';
      _calculateStats();
    });
  }

  void _calculateStats() {
    totalCotise = 0;
    membresCotises = 0;

    double montantParMembre = widget.montantCotisation ?? 0;

    for (var record in historique) {
      double montant = double.tryParse(record.montant.replaceAll('f', '').replaceAll(' ', '')) ?? 0;
      if (record.isPaid) {
        totalCotise += montant;
        membresCotises++;
      }
    }

    totalAttendu = totalMembres * montantParMembre;
  }

  @override
  Widget build(BuildContext context) {
    double pourcentagePaye = totalAttendu > 0 ? (totalCotise / totalAttendu) * 100 : 0;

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
              ),
            ),
            Text(
              tontineNom,
              style: GoogleFonts.roboto(
                color: Colors.grey[600],
                fontSize: 13,
              ),
            ),
          ],
        ),
        actions: [
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(20),
              splashColor: Colors.grey.withOpacity(0.4),
              hoverColor: Colors.grey.withOpacity(0.15),
              highlightColor: Colors.grey.withOpacity(0.2),
              child: Container(
                width: 40,
                height: 40,
                margin: const EdgeInsets.all(4),
                child: CircleAvatar(
                  radius: 16,
                  backgroundImage: const NetworkImage('https://via.placeholder.com/40'),
                  onBackgroundImageError: (_, __) {},
                  child: const Icon(Icons.person, size: 16),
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
                      'Historique',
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
                onTap: () => Navigator.pop(context),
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
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Column(
                  children: [
                    Text(
                      'Montant de cotisation : ${totalCotise.toInt()} f',
                      style: GoogleFonts.roboto(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _buildStatCard(
                    label: 'Total cotisé',
                    value: '${totalCotise.toInt()} fcfa',
                    icon: Icons.account_balance_wallet,
                  ),
                  const SizedBox(width: 8),
                  _buildStatCard(
                    label: 'Membres',
                    value: '$membresCotises / $totalMembres',
                    icon: Icons.people,
                  ),
                  const SizedBox(width: 8),
                  _buildStatCard(
                    label: 'Échéance',
                    value: '10 mai 2026',
                    icon: Icons.calendar_today,
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Statut des cotisations',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  SizedBox(
                    width: 150,
                    height: 150,
                    child: CustomPaint(
                      painter: PieChartPainter(
                        pourcentagePaye: pourcentagePaye / 100,
                      ),
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '${pourcentagePaye.toInt()}%',
                              style: GoogleFonts.roboto(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue[700],
                              ),
                            ),
                            Text(
                              'Payé',
                              style: GoogleFonts.roboto(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 24),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLegendItem(
                        color: Colors.blue[400]!,
                        label: 'Payé',
                        value: '$membresCotises membres',
                      ),
                      const SizedBox(height: 12),
                      _buildLegendItem(
                        color: Colors.grey[400]!,
                        label: 'En attente',
                        value: '${totalMembres - membresCotises} membres',
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cotisé',
                    style: GoogleFonts.roboto(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: totalAttendu > 0 ? totalCotise / totalAttendu : 0,
                    backgroundColor: Colors.grey[300],
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.blue[400]!),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(4),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${pourcentagePaye.toInt()}% complété',
                    style: GoogleFonts.roboto(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Détails des cotisations',
                style: GoogleFonts.roboto(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 12),
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: historique.length,
                itemBuilder: (context, index) {
                  final record = historique[index];
                  return _buildCotisationTile(record);
                },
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
          contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
        ),
      ),
    );
  }

  Widget _buildStatCard({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.grey[300]!),
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Text(
                    label,
                    style: GoogleFonts.roboto(
                      fontSize: 11,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Icon(icon, size: 16, color: Colors.blue[700]),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem({
    required Color color,
    required String label,
    required String value,
  }) {
    return Row(
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: GoogleFonts.roboto(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
            Text(
              value,
              style: GoogleFonts.roboto(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCotisationTile(CotisationRecord record) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: record.isPaid ? Colors.grey[50] : Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: record.isPaid ? Colors.grey[200]! : Colors.red[200]!,
        ),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(
              record.imageUrl ?? 'https://via.placeholder.com/50',
              width: 50,
              height: 50,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => Container(
                width: 50,
                height: 50,
                color: Colors.grey[300],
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
                  record.nom,
                  style: GoogleFonts.roboto(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  record.date,
                  style: GoogleFonts.roboto(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Montant : ${record.montant} | ${record.periode}',
                  style: GoogleFonts.roboto(
                    fontSize: 11,
                    color: Colors.grey[700],
                  ),
                ),
                if (record.isPaid)
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green[100],
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'Payé',
                      style: GoogleFonts.roboto(
                        fontSize: 11,
                        color: Colors.green[800],
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: record.isPaid ? Colors.blue[100] : Colors.red[100],
              shape: BoxShape.circle,
            ),
            child: Icon(
              record.isPaid ? Icons.check : Icons.close,
              color: record.isPaid ? Colors.blue[700] : Colors.red[700],
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}

class PieChartPainter extends CustomPainter {
  final double pourcentagePaye;

  PieChartPainter({required this.pourcentagePaye});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final paintBackground = Paint()
      ..color = Colors.grey[300]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30;

    canvas.drawCircle(center, radius - 15, paintBackground);

    final paintPaid = Paint()
      ..color = Colors.blue[400]!
      ..style = PaintingStyle.stroke
      ..strokeWidth = 30
      ..strokeCap = StrokeCap.round;

    double angle = pourcentagePaye * 2 * 3.14159;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 15),
      -3.14159 / 2,
      angle,
      false,
      paintPaid,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}