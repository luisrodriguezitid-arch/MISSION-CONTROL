// API de MISSION CONTROL (Express + MySQL). Misma API que usa el juego de Godot y la web de Angular.
const express = require('express'), cors = require('cors'), mysql = require('mysql2/promise');
const db = mysql.createPool({ host: process.env.DB_HOST || 'localhost', user: process.env.DB_USER || 'root',
  password: process.env.DB_PASS || '', database: process.env.DB_NAME || 'mission_control', dateStrings: true });
const app = express(); app.use(cors()); app.use(express.json());
const wrap = fn => (req, res) => fn(req, res).catch(e => { console.error(e); res.status(500).json({ error: { message: 'Error interno' } }); });
const bad = (res, msg, code = 400) => res.status(code).json({ error: { message: msg } });
const camel = r => ({ id: r.id, code: r.code, name: r.name, type: r.type, description: r.description, mass: r.mass, cost: r.cost,
  energyUse: r.energy_use, fuelCapacity: r.fuel_capacity, cargoCapacity: r.cargo_capacity, hullStrength: r.hull_strength, thrust: r.thrust, energyOutput: r.energy_output });
const parse = v => (typeof v === 'string' ? JSON.parse(v) : v);

app.get('/api/health', wrap(async (_q, res) => { await db.query('SELECT 1'); res.json({ status: 'ok', database: 'connected' }); }));

app.post('/api/users', wrap(async (req, res) => {
  const name = String(req.body.name || '').trim();
  if (name.length < 2 || name.length > 30) return bad(res, 'Nombre inválido', 422);
  await db.query('INSERT IGNORE INTO users (name) VALUES (?)', [name]);
  const [[u]] = await db.query('SELECT id, name FROM users WHERE name = ?', [name]); res.json(u);
}));
app.get('/api/users/:id/progress', wrap(async (req, res) => {
  const [rows] = await db.query("SELECT mission_id, MAX(score) best FROM results WHERE user_id = ? AND status = 'completed' GROUP BY mission_id", [req.params.id]);
  res.json({ completedMissionIds: rows.map(r => r.mission_id), bestScores: Object.fromEntries(rows.map(r => [r.mission_id, r.best])) });
}));
app.get('/api/planets', wrap(async (_q, res) => {
  const [r] = await db.query('SELECT * FROM planets');
  res.json(r.map(p => ({ id: p.id, name: p.name, unlockMissionId: p.unlock_mission_id, missionCount: p.mission_count })));
}));
app.get('/api/components', wrap(async (_q, res) => { const [r] = await db.query('SELECT * FROM components ORDER BY id'); res.json(r.map(camel)); }));
app.get('/api/missions', wrap(async (_q, res) => {
  const [r] = await db.query('SELECT data FROM missions ORDER BY id');
  res.json(r.map(x => { const m = parse(x.data); return { id: m.id, planetId: m.planetId, title: m.title }; }));
}));
app.get('/api/missions/:id', wrap(async (req, res) => {
  const [[r]] = await db.query('SELECT data FROM missions WHERE id = ?', [req.params.id]);
  r ? res.json(parse(r.data)) : bad(res, 'Misión no encontrada', 404);
}));
app.post('/api/ships', wrap(async (req, res) => {
  const { userId, name, missionId, components } = req.body;
  if (!userId || !missionId || !Array.isArray(components) || !components.length) return bad(res, 'Datos de nave inválidos', 422);
  const conn = await db.getConnection();
  try {
    await conn.beginTransaction();
    const [s] = await conn.query('INSERT INTO ships (user_id, mission_id, name) VALUES (?,?,?)', [userId, missionId, String(name).slice(0, 40)]);
    for (const c of components) {
      const [[comp]] = await conn.query('SELECT id FROM components WHERE code = ?', [c.code]);
      if (!comp) throw new Error('Pieza desconocida: ' + c.code);
      await conn.query('INSERT INTO ship_components VALUES (?,?,?)', [s.insertId, comp.id, Math.min(3, Math.max(1, c.quantity | 0))]);
    }
    await conn.commit(); res.status(201).json({ id: s.insertId });
  } catch (e) { await conn.rollback(); bad(res, e.message, 422); } finally { conn.release(); }
}));
app.post('/api/results', wrap(async (req, res) => {
  const b = req.body;
  if (!b.userId || !b.missionId || !b.shipId || !b.clientRef || !['completed', 'failed', 'aborted'].includes(b.status)) return bad(res, 'Resultado inválido', 422);
  await db.query('INSERT IGNORE INTO results (client_ref,user_id,mission_id,ship_id,score,status,fuel_remaining,energy_remaining,duration_seconds) VALUES (?,?,?,?,?,?,?,?,?)',
    [b.clientRef, b.userId, b.missionId, b.shipId, Math.min(10000, Math.max(0, b.score | 0)), b.status, b.fuelRemaining, b.energyRemaining, b.durationSeconds]);
  res.status(201).json({ ok: true });
}));

// --- Endpoints para la web ---
app.get('/api/leaderboard', wrap(async (req, res) => {
  const [r] = await db.query(`SELECT u.name player, r.mission_id missionId, MAX(r.score) score, MIN(r.duration_seconds) bestTime
    FROM results r JOIN users u ON u.id = r.user_id WHERE r.status = 'completed' ${req.query.missionId ? 'AND r.mission_id = ' + db.escape(req.query.missionId) : ''}
    GROUP BY u.id, r.mission_id ORDER BY score DESC LIMIT 50`);
  res.json(r);
}));
app.get('/api/stats', wrap(async (_q, res) => {
  const [[s]] = await db.query(`SELECT (SELECT COUNT(*) FROM users) players, COUNT(*) flights, COALESCE(SUM(status='completed'),0) completed, COALESCE(MAX(score),0) topScore FROM results`);
  res.json(s);
}));
app.get('/api/players/:name', wrap(async (req, res) => {
  const [[u]] = await db.query('SELECT id, name, created_at createdAt FROM users WHERE name = ?', [req.params.name]);
  if (!u) return bad(res, 'Piloto no encontrado', 404);
  const [runs] = await db.query('SELECT mission_id missionId, score, status, duration_seconds durationSeconds, created_at createdAt FROM results WHERE user_id = ? ORDER BY id DESC LIMIT 30', [u.id]);
  res.json({ ...u, runs });
}));

app.listen(process.env.PORT || 3000, () => console.log('API en http://localhost:3000/api'));
