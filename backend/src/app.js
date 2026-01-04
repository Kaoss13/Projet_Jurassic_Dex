
// src/app.js
require('dotenv').config();
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');
const path = require('path')


const DinosaursRouter = require('./routes/dinosaurs_routes');
const { ping /*, ensureSchema */ } = require('./db.js');
const {join} = require("node:path");

const app = express();
const PORT = 3010;

app.use(cors());
app.use(express.json());
app.use(morgan('dev'));


// Healthcheck
app.get('/dinosaur', async (req, res) => {
    try {
        const ok = await ping();
        res.json({ status: 'ok', db: ok });
    } catch (err) {
        res.status(500).json({ status: 'error', error: err.message });
    }
});

// Routes CRUD
app.use('/dinosaurs', DinosaursRouter);
app.use('/images', express.static(join(__dirname, '../public/images')));


(async () => {
    // ⚠️ Retire ensureSchema() si ta table existe déjà
    // await ensureSchema();

    app.listen(PORT, () => {
        console.log(`🚀 Server running on http://localhost:${PORT}`);
    });
})();
