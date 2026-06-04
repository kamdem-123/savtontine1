require('dotenv').config();

const express = require('express');
const mysql = require('mysql2/promise');
const cors = require('cors');
const bcrypt = require('bcryptjs');
const crypto = require('crypto');
const jwt = require('jsonwebtoken');

const app = express();
app.use(cors());
app.use(express.json());

// ─── CLÉ JWT ───
const JWT_SECRET = process.env.JWT_SECRET || 'votre_cle_secrete_tres_longue_a_changer_en_prod';

// ─── MIDDLEWARE AUTH ───
function authenticateToken(req, res, next) {
  const authHeader = req.headers['authorization'];
  const token = authHeader && authHeader.split(' ')[1]; // "Bearer TOKEN"

  if (!token) {
    return res.status(401).json({ message: 'Token manquant. Veuillez vous connecter.' });
  }

  jwt.verify(token, JWT_SECRET, (err, user) => {
    if (err) return res.status(403).json({ message: 'Token invalide ou expiré' });
    req.user = user; // { userId, email, role }
    next();
  });
}

// ─── LOGGING ───
// ⚠️ Correction ici : on vérifie que req.body existe avant substring
app.use((req, res, next) => {
  const now = new Date().toISOString();
  console.log(`\n[${now}] ➡️  ${req.method} ${req.url}`);

  const bodyStr = req.body ? JSON.stringify(req.body) : '';
  if (bodyStr) {
    console.log(`   Body:`, bodyStr.substring(0, 200));
  } else {
    console.log(`   Body: (vide)`);
  }

  next();
});

// ─── BREVO ───
const BREVO_API_KEY = process.env.BREVO_API_KEY;
const SENDER_EMAIL = process.env.SENDER_EMAIL || 'kamdemborice04@gmail.com';

async function fetchWithTimeout(url, options, timeout = 8000) {
  const controller = new AbortController();
  const id = setTimeout(() => controller.abort(), timeout);
  try {
    const response = await fetch(url, { ...options, signal: controller.signal });
    clearTimeout(id);
    return response;
  } catch (error) {
    clearTimeout(id);
    throw error;
  }
}

async function sendBrevoEmail(to, subject, htmlContent) {
  console.log(`   📧 Envoi email à ${to}...`);
  try {
    const response = await fetchWithTimeout(
      'https://api.brevo.com/v3/smtp/email',
      {
        method: 'POST',
        headers: {
          'accept': 'application/json',
          'api-key': BREVO_API_KEY,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          sender: { name: 'Savtontine', email: SENDER_EMAIL },
          to: [{ email: to }],
          subject: subject,
          htmlContent: htmlContent,
        }),
      },
      8000
    );

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`Brevo HTTP ${response.status}: ${errorText}`);
    }
    console.log(`   ✅ Email envoyé à ${to}`);
    return response.json();
  } catch (error) {
    console.error(`   ❌ Erreur Brevo:`, error.message);
    throw error;
  }
}

// ─── MYSQL ───
const db = mysql.createPool({
  host: process.env.DB_HOST || 'localhost',
  user: process.env.DB_USER || 'root',
  password: process.env.DB_PASSWORD || '',
  database: process.env.DB_NAME || 'formulaire_bd',
  waitForConnections: true,
  connectionLimit: 10,
  queueLimit: 0,
  connectTimeout: 10000,
});

let dbConnected = false;
db.getConnection()
  .then((conn) => {
    console.log('✅ MySQL connecté à', process.env.DB_NAME || 'formulaire_bd');
    dbConnected = true;
    conn.release();
  })
  .catch((err) => {
    console.error('❌ ERREUR MySQL:', err.message);
  });

// ─── HEALTHCHECK ───
app.get('/api/health', async (req, res) => {
  try {
    const [rows] = await db.execute('SELECT 1 as test');
    res.json({ status: 'ok', mysql: dbConnected ? 'connecté' : 'déconnecté', test: rows[0].test });
  } catch (e) {
    res.status(500).json({ status: 'erreur', mysql: 'déconnecté', error: e.message });
  }
});

// ─── STOCKAGE TEMPORAIRE ───
const pendingRegistrations = new Map();

// ═══════════════════════════════════════════════════════
// AUTHENTIFICATION
// ═══════════════════════════════════════════════════════
app.post('/api/send-code', async (req, res) => {
  try {
    const { prenom, nom, email, dateNaissance, password } = req.body;
    if (!email || !password || !prenom || !nom) {
      return res.status(400).json({ message: 'Tous les champs sont requis' });
    }

    const [existing] = await db.execute('SELECT id FROM users WHERE email = ?', [email]);
    if (existing.length > 0) {
      return res.status(400).json({ message: 'Email déjà utilisé' });
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const code = Math.floor(100000 + Math.random() * 900000).toString();

    pendingRegistrations.set(email, {
      prenom, nom, dateNaissance,
      passwordHash: hashedPassword,
      code,
      expires: Date.now() + 10 * 60 * 1000,
    });

    // ✅ Répondre IMMÉDIATEMENT à Flutter
    res.json({ success: true, message: 'Code envoyé' });

    // ✅ Envoyer l'email EN ARRIÈRE-PLAN (sans bloquer)
    sendBrevoEmail(
      email,
      'Votre code de vérification - Savtontine',
      `<div style="font-family:Arial;text-align:center;padding:40px;">
        <h2 style="color:#4A90D9;">Vérification</h2>
        <h1 style="letter-spacing:12px;font-size:42px;">${code}</h1>
        <p style="color:#888;">Expire dans 10 minutes.</p>
      </div>`
    ).catch(err => console.error('❌ Erreur envoi email:', err.message));

  } catch (error) {
    console.error('❌ send-code:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.post('/api/verify-code', async (req, res) => {
  try {
    const { email, code } = req.body;
    const pending = pendingRegistrations.get(email);

    if (!pending || pending.expires < Date.now()) {
      return res.status(400).json({ message: 'Code expiré ou invalide' });
    }
    if (pending.code !== code) {
      return res.status(400).json({ message: 'Code incorrect' });
    }

    const [result] = await db.execute(
      'INSERT INTO users (prenom, nom, email, date_naissance, password, email_verified) VALUES (?, ?, ?, ?, ?, ?)',
      [pending.prenom, pending.nom, email, pending.dateNaissance, pending.passwordHash, 1]
    );

    const userId = result.insertId;
    pendingRegistrations.delete(email);

    res.json({
      success: true,
      message: 'Inscription réussie !',
      userId, prenom: pending.prenom, nom: pending.nom,
      email, date_naissance: pending.dateNaissance,
    });
  } catch (error) {
    console.error('❌ verify-code:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ✅ LOGIN AVEC JWT TOKEN
app.post('/api/login', async (req, res) => {
  try {
    const { email, password } = req.body;
    if (!email || !password) {
      return res.status(400).json({ message: 'Email et mot de passe requis' });
    }

    const [users] = await db.execute('SELECT * FROM users WHERE email = ?', [email]);
    if (users.length === 0) {
      return res.status(400).json({ message: 'Email ou mot de passe incorrect' });
    }

    const user = users[0];
    const isValid = await bcrypt.compare(password, user.password);
    if (!isValid) {
      return res.status(400).json({ message: 'Email ou mot de passe incorrect' });
    }

    // Récupérer le rôle principal (admin prioritaire)
    const [roles] = await db.execute(
      `SELECT role FROM Participant WHERE user_id = ? ORDER BY role = 'admin' DESC LIMIT 1`,
      [user.id]
    );
    const role = roles.length > 0 ? roles[0].role : 'membre';

    // Générer le token JWT
    const token = jwt.sign(
      { userId: user.id, email: user.email, role: role },
      JWT_SECRET,
      { expiresIn: '7d' }
    );

    // Récupérer la tontine principale (si admin)
    const [tontines] = await db.execute(
      `SELECT t.*, p.id_participant
       FROM tontines t
       JOIN Participant p ON t.id = p.id_tontine
       WHERE p.user_id = ? AND p.role = 'admin'
       LIMIT 1`,
      [user.id]
    );
    const tontine = tontines[0] || null;

    res.json({
      success: true,
      token: token,              // ← Le frontend doit stocker ça
      id: user.id,
      prenom: user.prenom,
      nom: user.nom,
      email: user.email,
      date_naissance: user.date_naissance,
      photo: user.photo,
      role: role,
      tontineId: tontine?.id,
      nomTontine: tontine?.nom,
      nombreMembres: tontine?.nombre_membres,
      montant: tontine?.montant,
      dateCreation: tontine?.date_creation,
      participantId: tontine?.id_participant,
    });
  } catch (error) {
    console.error('❌ login:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.post('/api/upload-photo', async (req, res) => {
  try {
    const { email, photo } = req.body;
    if (!email || !photo) return res.status(400).json({ message: 'Email et photo requis' });
    await db.execute('UPDATE users SET photo = ? WHERE email = ?', [photo, email]);
    res.json({ success: true, message: 'Photo enregistrée !' });
  } catch (error) {
    console.error('❌ photo:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ═══════════════════════════════════════════════════════
// TONTINES (protégées par token)
// ═══════════════════════════════════════════════════════

// ✅ CRÉER UNE TONTINE — protégé par token
app.post('/api/tontines', authenticateToken, async (req, res) => {
  const conn = await db.getConnection();
  try {
    const { nom, nombreMembres, montant, dateCreation } = req.body;
    const finalUserId = req.user.userId; // ← Depuis le token

    if (!nom || !nombreMembres || !montant || !dateCreation) {
      return res.status(400).json({ message: 'Champs requis manquants' });
    }

    const codeInvitation = crypto.randomBytes(4).toString('hex').toUpperCase();

    await conn.beginTransaction();

    const [tontineResult] = await conn.execute(
      'INSERT INTO tontines (nom, nombre_membres, montant, date_creation, created_by, code_invitation) VALUES (?, ?, ?, ?, ?, ?)',
      [nom, nombreMembres, montant, dateCreation, finalUserId, codeInvitation]
    );
    const tontineId = tontineResult.insertId;

    await conn.execute(
      'INSERT INTO Participant (user_id, id_tontine, role, statut) VALUES (?, ?, ?, ?)',
      [finalUserId, tontineId, 'admin', 'actif']
    );

    await conn.commit();

    const lienInvitation = `savtontine://join?tontineId=${tontineId}&code=${codeInvitation}`;

    res.status(201).json({
      success: true,
      message: 'Tontine créée ! Vous êtes administrateur.',
      tontineId: tontineId,
      codeInvitation: codeInvitation,
      lienInvitation: lienInvitation,
    });
  } catch (error) {
    await conn.rollback();
    console.error('❌ création tontine:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  } finally {
    conn.release();
  }
});

app.put('/api/tontines/:id', authenticateToken, async (req, res) => {
  try {
    const tontineId = req.params.id;
    const { nom, nombreMembres, montant, dateCreation } = req.body;

    // Vérifier que l'utilisateur est admin de cette tontine
    const [check] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_tontine = ? AND user_id = ? AND role = ?',
      [tontineId, req.user.userId, 'admin']
    );
    if (check.length === 0) {
      return res.status(403).json({ message: 'Seul l\'admin peut modifier cette tontine' });
    }

    const [tontines] = await db.execute('SELECT id FROM tontines WHERE id = ?', [tontineId]);
    if (tontines.length === 0) return res.status(404).json({ message: 'Tontine non trouvée' });

    await db.execute(
      'UPDATE tontines SET nom = ?, nombre_membres = ?, montant = ?, date_creation = ? WHERE id = ?',
      [nom, nombreMembres, montant, dateCreation, tontineId]
    );
    res.json({ success: true, message: 'Tontine modifiée' });
  } catch (error) {
    console.error('❌ modif tontine:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.delete('/api/tontines/:id', authenticateToken, async (req, res) => {
  const conn = await db.getConnection();
  try {
    const tontineId = req.params.id;

    // Vérifier que l'utilisateur est admin
    const [check] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_tontine = ? AND user_id = ? AND role = ?',
      [tontineId, req.user.userId, 'admin']
    );
    if (check.length === 0) {
      return res.status(403).json({ message: 'Seul l\'admin peut supprimer cette tontine' });
    }

    const [tontines] = await db.execute('SELECT id FROM tontines WHERE id = ?', [tontineId]);
    if (tontines.length === 0) return res.status(404).json({ message: 'Tontine non trouvée' });

    await conn.beginTransaction();
    await conn.execute('DELETE FROM cotisations WHERE tontine_id = ?', [tontineId]);
    await conn.execute('DELETE FROM Participant WHERE id_tontine = ?', [tontineId]);
    await conn.execute('DELETE FROM tontines WHERE id = ?', [tontineId]);
    await conn.commit();

    res.json({ success: true, message: 'Tontine supprimée' });
  } catch (error) {
    await conn.rollback();
    console.error('❌ suppr tontine:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  } finally {
    conn.release();
  }
});

// ✅ REJOINDRE VIA LIEN — protégé par token
app.post('/api/tontines/:id/rejoindre', authenticateToken, async (req, res) => {
  try {
    const { id } = req.params;
    const { codeInvitation } = req.body;
    const userId = req.user.userId; // ← Depuis le token

    const [tontines] = await db.execute(
      'SELECT code_invitation FROM tontines WHERE id = ?',
      [id]
    );
    if (tontines.length === 0) {
      return res.status(404).json({ message: 'Tontine non trouvée' });
    }

    const expectedCode = tontines[0].code_invitation;
    if (expectedCode && expectedCode !== codeInvitation) {
      return res.status(403).json({ message: 'Code d\'invitation invalide' });
    }

    const [existing] = await db.execute(
      'SELECT id_participant FROM Participant WHERE user_id = ? AND id_tontine = ?',
      [userId, id]
    );
    if (existing.length > 0) {
      return res.status(409).json({ message: 'Vous êtes déjà membre de cette tontine' });
    }

    const [result] = await db.execute(
      'INSERT INTO Participant (user_id, id_tontine, role, statut) VALUES (?, ?, ?, ?)',
      [userId, id, 'membre', 'actif']
    );

    res.status(201).json({
      success: true,
      message: 'Vous avez rejoint la tontine avec succès',
      participantId: result.insertId,
    });
  } catch (error) {
    console.error('❌ rejoindre:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ✅ RÉCUPÉRER UNE TONTINE SPÉCIFIQUE (avec vérification d'accès)
app.get('/api/tontines/:id', authenticateToken, async (req, res) => {
  try {
    const tontineId = req.params.id;
    const userId = req.user.userId;

    const [rows] = await db.execute(
      `SELECT t.*, p.role, p.statut, p.id_participant
       FROM tontines t
       JOIN Participant p ON t.id = p.id_tontine
       WHERE t.id = ? AND p.user_id = ?
       LIMIT 1`,
      [tontineId, userId]
    );

    if (rows.length === 0) {
      return res.status(403).json({ message: 'Accès refusé à cette tontine' });
    }

    res.json({ success: true, tontine: rows[0] });
  } catch (error) {
    console.error('❌ get tontine:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ✅ MES TONTINES — protégé par token (plus besoin d'email en query)
app.get('/api/mes-tontines', authenticateToken, async (req, res) => {
  try {
    const userId = req.user.userId;

    const [tontines] = await db.execute(
      `SELECT t.*, p.role, p.statut as membre_statut, p.id_participant
       FROM tontines t
       JOIN Participant p ON t.id = p.id_tontine
       WHERE p.user_id = ?
       ORDER BY p.role = 'admin' DESC, t.created_at DESC`,
      [userId]
    );

    res.json({
      success: true,
      tontines: tontines,
      isAdmin: tontines.some(t => t.role === 'admin'),
    });
  } catch (error) {
    console.error('❌ mes-tontines:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.get('/api/tontines/utilisateur/:userId', authenticateToken, async (req, res) => {
  try {
    const userId = req.params.userId;
    const [tontines] = await db.execute(
      `SELECT t.*, p.role, p.id_participant
       FROM tontines t
       JOIN Participant p ON t.id = p.id_tontine
       WHERE p.user_id = ?
       ORDER BY t.id DESC`,
      [userId]
    );
    res.json({ success: true, tontines });
  } catch (error) {
    console.error('❌ tontines utilisateur:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ═══════════════════════════════════════════════════════
// PARTICIPANTS
// ═══════════════════════════════════════════════════════

app.get('/api/tontines/:id/participants', authenticateToken, async (req, res) => {
  try {
    const tontineId = req.params.id;

    // Vérifier que l'utilisateur a accès à cette tontine
    const [access] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_tontine = ? AND user_id = ?',
      [tontineId, req.user.userId]
    );
    if (access.length === 0) {
      return res.status(403).json({ message: 'Accès refusé' });
    }

    const [rows] = await db.execute(
      `SELECT p.id_participant, u.prenom, u.nom, u.email, u.photo,
              p.role, p.date_adhesion, p.statut
       FROM Participant p
       JOIN users u ON p.user_id = u.id
       WHERE p.id_tontine = ?
       ORDER BY p.role = 'admin' DESC, p.date_adhesion ASC`,
      [tontineId]
    );
    res.json({ success: true, participants: rows });
  } catch (error) {
    console.error('❌ participants:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.post('/api/tontines/:id/participants', authenticateToken, async (req, res) => {
  try {
    const tontineId = req.params.id;
    const { prenom, nom, email, role = 'membre' } = req.body;

    // Vérifier que l'appelant est admin
    const [check] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_tontine = ? AND user_id = ? AND role = ?',
      [tontineId, req.user.userId, 'admin']
    );
    if (check.length === 0) {
      return res.status(403).json({ message: 'Seul l\'admin peut ajouter des participants' });
    }

    let [users] = await db.execute('SELECT id FROM users WHERE email = ?', [email]);
    let userId;

    if (users.length === 0) {
      const tempPassword = Math.random().toString(36).slice(-8);
      const hashedPassword = await bcrypt.hash(tempPassword, 10);
      const [newUser] = await db.execute(
        'INSERT INTO users (prenom, nom, email, password, email_verified) VALUES (?, ?, ?, ?, ?)',
        [prenom, nom, email, hashedPassword, 0]
      );
      userId = newUser.insertId;
    } else {
      userId = users[0].id;
    }

    const [existing] = await db.execute(
      'SELECT id_participant FROM Participant WHERE user_id = ? AND id_tontine = ?',
      [userId, tontineId]
    );
    if (existing.length > 0) {
      return res.status(400).json({ message: 'Cet utilisateur est déjà membre' });
    }

    const [result] = await db.execute(
      'INSERT INTO Participant (user_id, id_tontine, role, statut) VALUES (?, ?, ?, ?)',
      [userId, tontineId, role, 'actif']
    );

    res.status(201).json({
      success: true,
      message: 'Participant ajouté',
      participantId: result.insertId,
    });
  } catch (error) {
    console.error('❌ ajout participant:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.delete('/api/participants/:id', authenticateToken, async (req, res) => {
  try {
    // Optionnel : vérifier que l'appelant est admin de la tontine concernée
    await db.execute('DELETE FROM Participant WHERE id_participant = ?', [req.params.id]);
    res.json({ success: true, message: 'Participant supprimé' });
  } catch (error) {
    console.error('❌ suppr participant:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ═══════════════════════════════════════════════════════
// COTISATIONS
// ═══════════════════════════════════════════════════════

app.post('/api/cotisations', authenticateToken, async (req, res) => {
  try {
    const { participantId, tontineId, montant, periode } = req.body;
    if (!participantId || !tontineId || !montant) {
      return res.status(400).json({ message: 'participantId, tontineId et montant requis' });
    }

    // Vérifier que le participantId appartient bien à l'utilisateur connecté
    const [check] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_participant = ? AND user_id = ?',
      [participantId, req.user.userId]
    );
    if (check.length === 0) {
      return res.status(403).json({ message: 'Cotisation non autorisée' });
    }

    await db.execute(
      'INSERT INTO cotisations (membre_id, tontine_id, montant, periode) VALUES (?, ?, ?, ?)',
      [participantId, tontineId, montant, periode || null]
    );
    res.status(201).json({ success: true, message: 'Cotisation enregistrée' });
  } catch (error) {
    console.error('❌ cotisation:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

app.get('/api/tontines/:id/cotisations', authenticateToken, async (req, res) => {
  try {
    const tontineId = req.params.id;

    // Vérifier l'accès
    const [access] = await db.execute(
      'SELECT id_participant FROM Participant WHERE id_tontine = ? AND user_id = ?',
      [tontineId, req.user.userId]
    );
    if (access.length === 0) {
      return res.status(403).json({ message: 'Accès refusé' });
    }

    const [cotisations] = await db.execute(
      `SELECT c.id, c.montant, c.periode, c.date_cotisation,
              p.id_participant, u.prenom, u.nom, u.photo
       FROM cotisations c
       JOIN Participant p ON c.membre_id = p.id_participant
       JOIN users u ON p.user_id = u.id
       WHERE c.tontine_id = ?
       ORDER BY c.date_cotisation DESC`,
      [tontineId]
    );
    res.json({ success: true, cotisations });
  } catch (error) {
    console.error('❌ cotisations:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ═══════════════════════════════════════════════════════
// UTILISATEURS
// ═══════════════════════════════════════════════════════

app.get('/api/users/check-email', async (req, res) => {
  try {
    const { email } = req.query;
    if (!email) return res.status(400).json({ message: 'Email requis' });
    const [users] = await db.execute('SELECT id FROM users WHERE email = ?', [email]);
    res.json({ exists: users.length > 0 });
  } catch (error) {
    console.error('❌ check-email:', error.message);
    res.status(500).json({ message: 'Erreur serveur' });
  }
});

// ═══════════════════════════════════════════════════════
// DÉMARRAGE
// ═══════════════════════════════════════════════════════
const PORT = process.env.PORT || 3000;
const HOST = '0.0.0.0';

app.listen(PORT, HOST, () => {
  console.log(`\n🚀 Serveur démarré sur http://${HOST}:${PORT}`);
  console.log(`🔐 JWT activé (secret: ${JWT_SECRET.substring(0, 8)}...)`);
  console.log(`📡 Healthcheck: http://localhost:${PORT}/api/health\n`);
});