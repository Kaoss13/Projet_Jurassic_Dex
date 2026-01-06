// =============================================================================
// dinosaurs_routes.js - Routes CRUD pour la gestion des dinosaures
// =============================================================================
// Ce fichier definit toutes les routes de l'API pour manipuler les dinosaures :
// - GET /dinosaurs      : Liste tous les dinosaures
// - POST /dinosaurs     : Cree un nouveau dinosaure
// - PUT /dinosaurs/:id  : Modifie un dinosaure existant
// - DELETE /dinosaurs/:id : Supprime un dinosaure
// =============================================================================

const express = require('express');
const router = express.Router();  // Cree un routeur Express
const { pool } = require('../db.js');  // Pool de connexions MySQL
const multer = require('multer');  // Middleware pour gerer l'upload de fichiers
const path = require('path');  // Utilitaire pour les chemins de fichiers
const fs = require('fs');  // Systeme de fichiers (lecture/ecriture)
const sharp = require('sharp');  // Bibliotheque de traitement d'images

// =============================================================================
// CONFIGURATION DE MULTER (Upload de fichiers)
// =============================================================================
// Multer gere le stockage des fichiers uploades (images des dinosaures)

const storage = multer.diskStorage({
    // Definit le dossier de destination des fichiers uploades
    destination: (req, file, cb) => {
        cb(null, path.join(__dirname, '../../public/images/'));
    },
    // Definit le nom du fichier : timestamp + nom original (espaces remplaces)
    // Ex: 1704556800000-mon_image.jpg
    filename: (req, file, cb) => {
        const safeOriginalFilename = file.originalname.replace(/\s+/g, '_');
        cb(null, `${Date.now()}-${safeOriginalFilename}`);
    }
});

// Filtre pour n'accepter que les fichiers image
// Accepte aussi application/octet-stream car iOS envoie parfois ce type
const fileFilter = (req, file, cb) => {
    const mt = (file.mimetype || '').toLowerCase();
    console.log('UPLOAD mimetype:', mt, 'filename:', file.originalname);
    if (mt.startsWith('image/') || mt === 'application/octet-stream') {
        cb(null, true);  // Accepte le fichier
    } else {
        cb(new Error('Type de fichier non autorise (images uniquement)'));
    }
};

// Configuration finale de multer
const upload = multer({
    storage,
    fileFilter,
    limits: { fileSize: 5 * 1024 * 1024 }  // Limite : 5 Mo
});

// =============================================================================
// FONCTION DE CONVERSION EN JPEG
// =============================================================================
// Convertit toute image uploadee en JPEG pour uniformiser le format
// et reduire la taille des fichiers

async function ensureJpeg(file) {
    const originalPath = file.path;
    const originalName = file.filename;
    const mime = (file.mimetype || '').toLowerCase();

    // Si deja en JPEG, pas besoin de convertir
    if (mime === 'image/jpeg' || mime === 'image/jpg') {
        return { finalName: originalName, finalPath: originalPath };
    }

    // Prepare le nouveau nom avec extension .jpg
    const baseName = originalName.replace(/\.[^.]+$/, '');
    const targetName = `${baseName}.jpg`;
    const targetPath = path.join(path.dirname(originalPath), targetName);

    try {
        // Sharp convertit l'image en JPEG avec qualite 90%
        await sharp(originalPath).jpeg({ quality: 90 }).toFile(targetPath);
    } catch (err) {
        // Si la conversion echoue, supprime le fichier et renvoie une erreur
        try { fs.unlinkSync(originalPath); } catch (_) {}
        throw new Error('Fichier non image ou illisible (conversion JPEG echouee)');
    }

    // Supprime le fichier original apres conversion
    try {
        fs.unlinkSync(originalPath);
    } catch (err) {
        if (err.code !== 'ENOENT') console.error('Erreur suppression original:', err.message);
    }

    return { finalName: targetName, finalPath: targetPath };
}

// =============================================================================
// GET /dinosaurs - Liste tous les dinosaures
// =============================================================================
router.get('/', async (req, res) => {
    try {
        // Execute la requete SQL pour recuperer tous les dinosaures
        const [rows] = await pool.query('SELECT * FROM Dinosaur');
        
        // Ajoute l'URL publique de l'image pour chaque dinosaure
        // ImageUrl contient juste le nom du fichier, on construit l'URL complete
        const withUrls = rows.map(r => ({
            ...r,  // Spread operator : copie toutes les proprietes
            ImagePublicUrl: r.ImageUrl ? `/images/${r.ImageUrl}` : null
        }));
        
        res.json(withUrls);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// =============================================================================
// POST /dinosaurs - Cree un nouveau dinosaure
// =============================================================================
// upload.single('image') : attend un fichier dans le champ 'image' du formulaire
router.post('/', upload.single('image'), async (req, res) => {
    try {
        // Extraction des donnees du body de la requete (destructuration)
        const { Name, Height, Weight, Length, Era, Food, ImageUrl, Description } = req.body;
        
        // Validation : verifie que tous les champs obligatoires sont presents
        if (!Name || !Height || !Weight || !Length || !Era || !Food) {
            return res.status(400).json({ error: 'Champs obligatoires manquants' });
        }

        // Traitement de l'image si un fichier a ete uploade
        let imageFileName = null;
        if (req.file) {
            const { finalName } = await ensureJpeg(req.file);
            imageFileName = finalName;
        }

        // Insertion en base de donnees avec requete parametree
        // Les ? sont remplaces par les valeurs du tableau (protection SQL injection)
        const [result] = await pool.query(
            `INSERT INTO Dinosaur (Name, Height, Weight, Length, Era, Food, ImageUrl, Description)
             VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
            [Name, Height, Weight, Length, Era, Food, imageFileName, Description || null]
        );

        // Recupere l'enregistrement cree pour le renvoyer au client
        const insertedId = result.insertId;
        const [rows] = await pool.query('SELECT * FROM Dinosaur WHERE Id = ?', [insertedId]);
        const record = rows[0];
        const publicUrl = imageFileName ? `/images/${imageFileName}` : null;

        // Retourne le dinosaure cree avec code 201 (Created)
        res.status(201).json({ ...record, ImagePublicUrl: publicUrl });
    } catch (err) {
        const status = (err.message || '').includes('conversion JPEG') ? 400 : 500;
        res.status(status).json({ error: err.message });
    }
});

// =============================================================================
// PUT /dinosaurs/:id - Modifie un dinosaure existant
// =============================================================================
// :id est un parametre de route, accessible via req.params.id
router.put('/:id', upload.single('image'), async (req, res) => {
    try {
        const { Name, Height, Weight, Length, Era, Food, ImageUrl, Description } = req.body;
        const id = req.params.id;  // Recupere l'ID depuis l'URL

        if (!Name || !Height || !Weight || !Length || !Era || !Food) {
            return res.status(400).json({ error: 'Champs obligatoires manquants' });
        }

        // Si une nouvelle image est uploadee, on la traite
        // Sinon on garde l'URL existante passee dans ImageUrl
        let imageFileName = ImageUrl || null;
        if (req.file) {
            const { finalName } = await ensureJpeg(req.file);
            imageFileName = finalName;
        }

        // Mise a jour en base de donnees
        await pool.query(
            `UPDATE Dinosaur
             SET Name = ?, Height = ?, Weight = ?, Length = ?, Era = ?, Food = ?, ImageUrl = ?, Description = ?
             WHERE Id = ?`,
            [Name, Height, Weight, Length, Era, Food, imageFileName, Description || null, id]
        );

        // Recupere et retourne l'enregistrement mis a jour
        const [rows] = await pool.query('SELECT * FROM Dinosaur WHERE Id = ?', [id]);
        const record = rows[0];
        if (!record) return res.status(404).json({ error: 'Dinosaur not found' });

        const publicUrl = imageFileName ? `/images/${imageFileName}` : null;
        res.status(200).json({ ...record, ImagePublicUrl: publicUrl });
    } catch (err) {
        const status = (err.message || '').includes('conversion JPEG') ? 400 : 500;
        res.status(status).json({ error: err.message });
    }
});

// =============================================================================
// DELETE /dinosaurs/:id - Supprime un dinosaure
// =============================================================================
router.delete('/:id', async (req, res) => {
    try {
        const { id } = req.params;

        // Verifie que le dinosaure existe avant de le supprimer
        const [rows] = await pool.query('SELECT * FROM Dinosaur WHERE Id = ?', [id]);
        if (rows.length === 0) {
            return res.status(404).json({ error: 'Dinosaur not found' });
        }

        // Supprime l'enregistrement de la base de donnees
        await pool.query('DELETE FROM Dinosaur WHERE Id = ?', [id]);

        // Supprime aussi le fichier image associe s'il existe
        const imageFileName = rows[0].ImageUrl;
        if (imageFileName) {
            const imagePath = path.join(__dirname, '../../public/images', imageFileName);
            if (fs.existsSync(imagePath)) {
                fs.unlinkSync(imagePath);
            }
        }

        // Retourne 204 No Content (suppression reussie, pas de body)
        res.status(204).send();
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// Exporte le routeur pour utilisation dans app.js
module.exports = router;
