const mysql = require('mysql2/promise');

async function setup() {
  try {
    const connection = await mysql.createConnection({
      host: 'localhost',
      user: 'root',
      password: '',
    });

    // Supprimer et recréer proprement
    await connection.query('DROP DATABASE IF EXISTS formulaire_bd');
    await connection.query('CREATE DATABASE formulaire_bd');
    console.log('✅ Base formulaire_bd créée');

    await connection.query('USE formulaire_bd');

    await connection.query(`
      CREATE TABLE users (
        id INT AUTO_INCREMENT PRIMARY KEY,
        prenom VARCHAR(100) NOT NULL,
        nom VARCHAR(100) NOT NULL,
        email VARCHAR(191) UNIQUE NOT NULL,
        date_naissance VARCHAR(20) NOT NULL,
        password VARCHAR(255) NOT NULL,
        created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
      )
    `);
    console.log('✅ Table users créée');

    await connection.end();
  } catch (err) {
    console.log('❌ Erreur:', err.message);
  }
}

setup();