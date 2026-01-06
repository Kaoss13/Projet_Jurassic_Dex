// =============================================================================
// app.js - Point d'entree principal du serveur Express
// =============================================================================
// Ce fichier configure et demarre le serveur HTTP qui gere l'API REST.
// Il utilise Express.js, un framework minimaliste pour Node.js.
// =============================================================================

// Charge les variables d'environnement depuis le fichier .env
// Cela permet de stocker des informations sensibles (mots de passe, ports)
// en dehors du code source
require('dotenv').config();

// Import des modules necessaires
const express = require('express');  // Framework web pour creer l'API
const cors = require('cors');        // Middleware pour autoriser les requetes cross-origin
const morgan = require('morgan');    // Middleware de logging des requetes HTTP
const path = require('path');        // Utilitaire pour gerer les chemins de fichiers

// Import des modules locaux
const DinosaursRouter = require('./routes/dinosaurs_routes');  // Routes CRUD dinosaures
const { ping } = require('./db.js');                           // Fonction de test connexion DB
const { join } = require("node:path");

// Creation de l'application Express
const app = express();

// Port d'ecoute du serveur (3010 par defaut)
const PORT = 3010;

// =============================================================================
// MIDDLEWARES
// =============================================================================
// Les middlewares sont des fonctions executees pour chaque requete.
// Ils peuvent modifier la requete/reponse ou effectuer des actions.

// CORS : autorise les requetes depuis d'autres domaines (ex: app Flutter)
// Sans cela, le navigateur bloquerait les requetes depuis localhost:3000
app.use(cors());

// Parse automatiquement le body JSON des requetes
// Transforme req.body en objet JavaScript
app.use(express.json());

// Logger les requetes HTTP dans la console (mode developpement)
// Affiche: GET /dinosaurs 200 12ms
app.use(morgan('dev'));

// =============================================================================
// ROUTES
// =============================================================================

// Route de healthcheck : permet de verifier que le serveur et la DB fonctionnent
app.get('/dinosaur', async (req, res) => {
    try {
        // Teste la connexion a la base de donnees
        const ok = await ping();
        res.json({ status: 'ok', db: ok });
    } catch (err) {
        res.status(500).json({ status: 'error', error: err.message });
    }
});

// Monte le routeur des dinosaures sur /dinosaurs
// Toutes les routes definies dans dinosaurs_routes.js seront prefixees par /dinosaurs
// Ex: GET /dinosaurs, POST /dinosaurs, PUT /dinosaurs/:id
app.use('/dinosaurs', DinosaursRouter);

// Sert les fichiers statiques (images) depuis le dossier public/images
// Permet d'acceder aux images via /images/nom_fichier.jpg
app.use('/images', express.static(join(__dirname, '../public/images')));

// =============================================================================
// GESTION DES ERREURS
// =============================================================================

// Middleware 404 : capture toutes les routes non definies
app.use((req, res) => {
    res.status(404).json({ error: 'Route non trouvee' });
});

// Middleware d'erreur global : capture toutes les erreurs non gerees
// Evite que le serveur ne crash en cas d'erreur
app.use((err, req, res, next) => {
    console.error('Erreur serveur:', err.message);
    res.status(err.status || 500).json({
        // En production, on cache les details de l'erreur
        error: process.env.NODE_ENV === 'production' 
            ? 'Erreur serveur interne' 
            : err.message
    });
});

// =============================================================================
// DEMARRAGE DU SERVEUR
// =============================================================================

// Fonction auto-executee asynchrone (IIFE)
// Permet d'utiliser await au niveau racine du fichier
(async () => {
    // Demarre le serveur HTTP sur le port specifie
    app.listen(PORT, () => {
        console.log(`Server running on http://localhost:${PORT}`);
    });
})();
