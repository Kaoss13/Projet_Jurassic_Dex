
const mysql = require('mysql2/promise');

const pool = mysql.createPool({
    host: "localhost",
    port: Number(3307),
    user: "root",
    password: "root",
    database: "jurassicdex",
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0
});

async function ping() {
    const [rows] = await pool.query('SELECT 1 AS ok');
    return rows[0];
}


module.exports = { pool, ping };
