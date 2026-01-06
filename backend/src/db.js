// =============================================================================
// db.js - Module de connexion a la base de donnees MySQL
// =============================================================================
// Ce fichier gere la connexion a MySQL en utilisant un pool de connexions.
// Un pool permet de reutiliser les connexions au lieu d'en creer une nouvelle
// a chaque requete, ce qui ameliore les performances.
// =============================================================================

// mysql2/promise : version Promise de mysql2 pour utiliser async/await
const mysql = require('mysql2/promise');

// =============================================================================
// CONFIGURATION DU POOL DE CONNEXIONS
// =============================================================================
// createPool() cree un ensemble de connexions reutilisables.
// Les valeurs sont lues depuis les variables d'environnement (.env)
// avec des valeurs par defaut si non definies.

const pool = mysql.createPool({
    // Adresse du serveur MySQL (localhost en developpement)
    host: process.env.DB_HOST || 'localhost',
    
    // Port MySQL (3307 si Docker, 3306 par defaut pour MySQL natif)
    port: Number(process.env.DB_PORT) || 3307,
    
    // Identifiants de connexion
    user: process.env.DB_USER || 'root',
    password: process.env.DB_PASSWORD || 'root',
    
    // Nom de la base de donnees
    database: process.env.DB_NAME || 'jurassicdex',
    
    // Options du pool :
    // - waitForConnections : attend si toutes les connexions sont occupees
    // - connectionLimit : nombre max de connexions simultanees
    // - queueLimit : nombre max de requetes en attente (0 = illimite)
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

// =============================================================================
// FONCTION PING
// =============================================================================
// Teste si la connexion a la base de donnees fonctionne.
// Utilisee par la route /dinosaur (healthcheck) pour verifier l'etat du serveur.

async function ping() {
    // Execute une requete simple qui retourne toujours 1
    // Si ca fonctionne, la connexion est OK
    const [rows] = await pool.query('SELECT 1 AS ok');
    return rows[0];
}

// Export du pool et de la fonction ping pour utilisation dans les autres modules
module.exports = { pool, ping };
