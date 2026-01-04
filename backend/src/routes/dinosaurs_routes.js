
// src/routes/dinosaurs_routes.js
const express = require('express');
const router = express.Router();
const { pool } = require('../db.js');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const sharp = require('sharp'); // <-- conversion

const storage = multer.diskStorage({
    destination: (req, file, cb) => {
        cb(null, path.join(__dirname, '../../public/images/'));
    },
    filename: (req, file, cb) => {
        const safeOriginalFilename = file.originalname.replace(/\s+/g, '_');
        cb(null, `${Date.now()}-${safeOriginalFilename}`);
    }
});

/**
 * ✅ fileFilter "large" :
 * - accepte toutes les images (image/*)
 * - ET accepte application/octet-stream (souvent envoyé par iOS quand l’extension manque)
 */
const fileFilter = (req, file, cb) => {
    const mt = (file.mimetype || '').toLowerCase();
    console.log('UPLOAD mimetype:', mt, 'filename:', file.originalname); // aide au debug
    if (mt.startsWith('image/') || mt === 'application/octet-stream') cb(null, true);
    else cb(new Error('Type de fichier non autorisé (images uniquement)'));
};

const upload = multer({
    storage,
    fileFilter,
    limits: { fileSize: 5 * 1024 * 1024 } // 5MB
});

/**
 * Convertit systématiquement vers JPEG si ce n'est pas déjà du JPEG/JPG.
 * Renvoie { finalName, finalPath }. Supprime l’original si conversion.
 */
async function ensureJpeg(file) {
    const originalPath = file.path;
    const originalName = file.filename;
    const mime = (file.mimetype || '').toLowerCase();

    // Si déjà JPEG/JPG -> garder tel quel
    if (mime === 'image/jpeg' || mime === 'image/jpg') {
        return { finalName: originalName, finalPath: originalPath };
    }

    // Sinon conversion JPEG
    const baseName = originalName.replace(/\.[^.]+$/, ''); // enlève extension s'il y en a
    const targetName = `${baseName}.jpg`;
    const targetPath = path.join(path.dirname(originalPath), targetName);

    try {
        await sharp(originalPath).jpeg({ quality: 90 }).toFile(targetPath);
    } catch (err) {
        // Si sharp ne parvient pas à lire le fichier (pas une image), supprimer et renvoyer 400
        try { fs.unlinkSync(originalPath); } catch (_) {}
        throw new Error('Fichier non image ou illisible (conversion JPEG échouée)');
    }

    // Supprime l’original
    try {
        fs.unlinkSync(originalPath);
    } catch (err) {
        if (err.code !== 'ENOENT') console.error('Erreur suppression original:', err.message);
    }

    return { finalName: targetName, finalPath: targetPath };
}

// GET /dinosaurs — liste (avec URL publique)
router.get('/', async (req, res) => {
    try {
        const [rows] = await pool.query('SELECT * FROM Dinosaur');
        const withUrls = rows.map(r => ({
            ...r,
            ImagePublicUrl: r.ImageUrl ? `/images/${r.ImageUrl}` : null
        }));
        res.json(withUrls);
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});

// POST /dinosaurs — création
router.post('/', upload.single('image'), async (req, res) => {
    try {
        const { Name, Height, Weight, Length, Era, Food, ImageUrl, Description } = req.body;
        if (!Name || !Height || !Weight || !Length || !Era || !Food) {
            return res.status(400).json({ error: 'Champs obligatoires manquants' });
        }

        let imageFileName = null;
        if (req.file) {
            const { finalName } = await ensureJpeg(req.file);
            imageFileName = finalName;
        }

        const [result] = await pool.query(
            `INSERT INTO Dinosaur (Name, Height, Weight, Length, Era, Food, ImageUrl, Description)
       VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
            [Name, Height, Weight, Length, Era, Food, imageFileName, Description || null]
        );

        const insertedId = result.insertId;
        const [rows] = await pool.query('SELECT * FROM Dinosaur WHERE Id = ?', [insertedId]);
        const record = rows[0];
        const publicUrl = imageFileName ? `/images/${imageFileName}` : null;

        res.status(201).json({ ...record, ImagePublicUrl: publicUrl });
    } catch (err) {
        // Si la conversion échoue → renvoyer 400 pour signaler “fichier non image”
        const status = (err.message || '').includes('conversion JPEG') ? 400 : 500;
        res.status(status).json({ error: err.message });
    }
});

// PUT /dinosaurs/:id — mise à jour
router.put('/:id', upload.single('image'), async (req, res) => {
    try {
        const { Name, Height, Weight, Length, Era, Food, ImageUrl, Description } = req.body;
        const id = req.params.id;

        if (!Name || !Height || !Weight || !Length || !Era || !Food) {
            return res.status(400).json({ error: 'Champs obligatoires manquants' });
        }

        let imageFileName = ImageUrl || null;
        if (req.file) {
            const { finalName } = await ensureJpeg(req.file);
            imageFileName = finalName;
        }

        await pool.query(
            `UPDATE Dinosaur
       SET Name = ?, Height = ?, Weight = ?, Length = ?, Era = ?, Food = ?, ImageUrl = ?, Description = ?
       WHERE Id = ?`,
            [Name, Height, Weight, Length, Era, Food, imageFileName, Description || null, id]
        );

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


router.delete('/:id', async (req, res) => {
    try {
        const { id } = req.params;

        // Vérifier si l'ID existe
        const [rows] = await pool.query('SELECT * FROM Dinosaur WHERE Id = ?', [id]);
        if (rows.length === 0) {
            return res.status(404).json({ error: 'Dinosaur not found' });
        }

        // Supprimer l'enregistrement
        await pool.query('DELETE FROM Dinosaur WHERE Id = ?', [id]);

        // Supprimer l'image si elle existe
        const imageFileName = rows[0].ImageUrl;
        if (imageFileName) {
            const fs = require('fs');
            const path = require('path');
            const imagePath = path.join(__dirname, '../public/images', imageFileName);
            if (fs.existsSync(imagePath)) {
                fs.unlinkSync(imagePath);
            }
        }

        res.status(204).send(); // Pas de contenu après suppression
    } catch (err) {
        res.status(500).json({ error: err.message });
    }
});


module.exports = router;
