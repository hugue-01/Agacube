#!/usr/bin/env bash
set -e
echo "==> Creating AGACUBE REFRESHES project scaffold..."

# Top-level files
cat > README.md <<'EOF'
AGACUBE REFRESHES - Accounting Dashboard

Full-stack scaffold for a bar accounting system:
- Frontend: React + Vite + Tailwind + Chart.js
- Backend: Node.js + Express + Sequelize (Postgres)
- Auth: JWT
- DB: PostgreSQL
- Docker compose: Postgres + backend + frontend

Run locally:
1) Clone your repo and create a branch:
   git clone https://github.com/hugue-01/Agacube.git
   cd Agacube
   git checkout -b feature/agacube-refreshes-init

2) Run this script to create files:
   chmod +x create_agacube_full.sh
   ./create_agacube_full.sh

3) Install dependencies:
   cd backend
   npm install
   cd ../frontend
   npm install

4) Create DB & run migrations (or use docker-compose):
   docker-compose up --build
   # backend will be at http://localhost:4000
   # frontend will be at http://localhost:5173

5) Commit & push:
   git add .
   git commit -m "chore: add Agacube Refreshes scaffold (backend + frontend + docker-compose)"
   git push -u origin feature/agacube-refreshes-init

6) Create a Pull Request: use GitHub web UI or:
   gh pr create --fill --title "Add Agacube Refreshes scaffold" --body "Adds backend, frontend, docker-compose and DB schema" --base main --head feature/agacube-refreshes-init

IMPORTANT:
- Revoke any PAT you posted publicly.
- Do not share tokens in chat. Use the GitHub CLI or the web UI for secure auth.

EOF

cat > .gitignore <<'EOF'
# Node
node_modules/
dist/
.env
npm-debug.log*
yarn-debug.log*
yarn-error.log*

# MacOS
.DS_Store

# Logs
logs
*.log

# Vite
node_modules/
dist/
EOF

cat > LICENSE <<'EOF'
MIT License

Copyright (c) 2025 AGACUBE

Permission is hereby granted, free of charge, to any person obtaining a copy...
(standard MIT license text)
EOF

# docker-compose
cat > docker-compose.yml <<'EOF'
version: '3.8'
services:
  db:
    image: postgres:15
    environment:
      POSTGRES_USER: agacube
      POSTGRES_PASSWORD: agacube_pass
      POSTGRES_DB: agacube_dev
    volumes:
      - db_data:/var/lib/postgresql/data
    ports:
      - "5432:5432"

  backend:
    build: ./backend
    command: npm run dev
    working_dir: /app
    volumes:
      - ./backend:/app
      - /app/node_modules
    environment:
      - DATABASE_URL=postgres://agacube:agacube_pass@db:5432/agacube_dev
      - JWT_SECRET=change_this_secret
      - PORT=4000
    ports:
      - "4000:4000"
    depends_on:
      - db

  frontend:
    build: ./frontend
    command: npm run dev -- --host
    working_dir: /app
    volumes:
      - ./frontend:/app
      - /app/node_modules
    environment:
      - VITE_API_BASE_URL=http://localhost:4000
    ports:
      - "5173:5173"
    depends_on:
      - backend

volumes:
  db_data:
EOF

# SQL schema
mkdir -p sql
cat > sql/schema.sql <<'EOF'
-- PostgreSQL schema for AGACUBE REFRESHES

CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

CREATE TABLE IF NOT EXISTS users (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  role VARCHAR(10) NOT NULL DEFAULT 'staff',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS transactions (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  date DATE NOT NULL,
  type VARCHAR(20) NOT NULL,
  amount NUMERIC(14,2) NOT NULL,
  category VARCHAR(255),
  description TEXT,
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS inventory_items (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  name VARCHAR(255) NOT NULL,
  sku VARCHAR(100),
  quantity NUMERIC(12,2) DEFAULT 0,
  unit_cost NUMERIC(12,2) DEFAULT 0,
  unit_price NUMERIC(12,2) DEFAULT 0,
  created_by UUID REFERENCES users(id) ON DELETE SET NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS settings (
  id SERIAL PRIMARY KEY,
  business_name VARCHAR(255),
  currency VARCHAR(10) DEFAULT 'RWF',
  timezone VARCHAR(50) DEFAULT 'UTC',
  updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
EOF

# Backend files
mkdir -p backend/src backend/src/models backend/src/routes backend/src/middleware backend/src/config
cat > backend/package.json <<'EOF'
{
  "name": "agacube-backend",
  "version": "1.0.0",
  "main": "src/index.js",
  "license": "MIT",
  "scripts": {
    "start": "node src/index.js",
    "dev": "nodemon src/index.js"
  },
  "dependencies": {
    "bcrypt": "^5.1.0",
    "cors": "^2.8.5",
    "csv-writer": "^1.6.0",
    "dotenv": "^16.0.0",
    "express": "^4.18.2",
    "html-pdf": "^3.0.1",
    "jsonwebtoken": "^9.0.0",
    "pg": "^8.10.0",
    "sequelize": "^6.32.1"
  },
  "devDependencies": {
    "nodemon": "^2.0.22"
  }
}
EOF

cat > backend/.env.example <<'EOF'
PORT=4000
DATABASE_URL=postgres://agacube:agacube_pass@db:5432/agacube_dev
JWT_SECRET=your_jwt_secret_here
JWT_EXPIRES_IN=7d
EOF

cat > backend/src/index.js <<'EOF'
const app = require('./app');
const { sequelize } = require('./models');
const PORT = process.env.PORT || 4000;

async function start() {
  try {
    await sequelize.authenticate();
    console.log('DB connected');
    await sequelize.sync();
    app.listen(PORT, () => {
      console.log(`Server listening on http://localhost:${PORT}`);
    });
  } catch (err) {
    console.error('Unable to start server', err);
    process.exit(1);
  }
}

start();
EOF

cat > backend/src/app.js <<'EOF'
require('dotenv').config();
const express = require('express');
const cors = require('cors');

const authRoutes = require('./routes/auth');
const transactionsRoutes = require('./routes/transactions');
const inventoryRoutes = require('./routes/inventory');
const usersRoutes = require('./routes/users');
const reportsRoutes = require('./routes/reports');

const app = express();
app.use(cors());
app.use(express.json());

app.use('/api/auth', authRoutes);
app.use('/api/transactions', transactionsRoutes);
app.use('/api/inventory', inventoryRoutes);
app.use('/api/users', usersRoutes);
app.use('/api/reports', reportsRoutes);

app.get('/', (req, res) => res.json({ ok: true, app: 'AGACUBE REFRESHES API' }));

module.exports = app;
EOF

cat > backend/src/config/database.js <<'EOF'
require('dotenv').config();
const { Sequelize } = require('sequelize');

const connectionString = process.env.DATABASE_URL || 'postgres://agacube:agacube_pass@db:5432/agacube_dev';

const sequelize = new Sequelize(connectionString, {
  dialect: 'postgres',
  logging: false
});

module.exports = sequelize;
EOF

cat > backend/src/models/index.js <<'EOF'
const Sequelize = require('sequelize');
const sequelize = require('../config/database');

const User = require('./user')(sequelize, Sequelize.DataTypes);
const Transaction = require('./transaction')(sequelize, Sequelize.DataTypes);
const InventoryItem = require('./inventoryItem')(sequelize, Sequelize.DataTypes);
const Setting = require('./setting')(sequelize, Sequelize.DataTypes);

User.hasMany(Transaction, { foreignKey: 'created_by' });
Transaction.belongsTo(User, { foreignKey: 'created_by' });

User.hasMany(InventoryItem, { foreignKey: 'created_by' });
InventoryItem.belongsTo(User, { foreignKey: 'created_by' });

module.exports = {
  sequelize,
  Sequelize,
  User,
  Transaction,
  InventoryItem,
  Setting
};
EOF

cat > backend/src/models/user.js <<'EOF'
module.exports = (sequelize, DataTypes) => {
  const User = sequelize.define('user', {
    id: { type: DataTypes.UUID, defaultValue: DataTypes.UUIDV4, primaryKey: true },
    name: { type: DataTypes.STRING, allowNull: false },
    email: { type: DataTypes.STRING, allowNull: false, unique: true },
    password_hash: { type: DataTypes.STRING, allowNull: false },
    role: { type: DataTypes.ENUM('admin', 'staff'), defaultValue: 'staff' }
  }, {
    tableName: 'users',
    underscored: true,
    timestamps: true
  });

  return User;
};
EOF

cat > backend/src/models/transaction.js <<'EOF'
module.exports = (sequelize, DataTypes) => {
  const Transaction = sequelize.define('transaction', {
    id: { type: DataTypes.UUID, defaultValue: DataTypes.UUIDV4, primaryKey: true },
    date: { type: DataTypes.DATEONLY, allowNull: false },
    type: { type: DataTypes.ENUM('sale', 'expense', 'purchase'), allowNull: false },
    amount: { type: DataTypes.DECIMAL(14, 2), allowNull: false },
    category: { type: DataTypes.STRING, allowNull: true },
    description: { type: DataTypes.TEXT, allowNull: true }
  }, {
    tableName: 'transactions',
    underscored: true,
    timestamps: true
  });

  return Transaction;
};
EOF

cat > backend/src/models/inventoryItem.js <<'EOF'
module.exports = (sequelize, DataTypes) => {
  const InventoryItem = sequelize.define('inventory_item', {
    id: { type: DataTypes.UUID, defaultValue: DataTypes.UUIDV4, primaryKey: true },
    name: { type: DataTypes.STRING, allowNull: false },
    sku: { type: DataTypes.STRING, allowNull: true },
    quantity: { type: DataTypes.FLOAT, defaultValue: 0 },
    unit_cost: { type: DataTypes.DECIMAL(12, 2), defaultValue: 0 },
    unit_price: { type: DataTypes.DECIMAL(12, 2), defaultValue: 0 }
  }, {
    tableName: 'inventory_items',
    underscored: true,
    timestamps: true
  });

  return InventoryItem;
};
EOF

cat > backend/src/models/setting.js <<'EOF'
module.exports = (sequelize, DataTypes) => {
  const Setting = sequelize.define('setting', {
    id: { type: DataTypes.INTEGER, primaryKey: true, autoIncrement: true },
    business_name: { type: DataTypes.STRING, allowNull: true },
    currency: { type: DataTypes.STRING, defaultValue: 'RWF' },
    timezone: { type: DataTypes.STRING, defaultValue: 'UTC' }
  }, {
    tableName: 'settings',
    underscored: true,
    timestamps: true
  });

  return Setting;
};
EOF

cat > backend/src/middleware/auth.js <<'EOF'
const jwt = require('jsonwebtoken');
const { User } = require('../models');
const secret = process.env.JWT_SECRET || 'keyboard-cat';

async function authMiddleware(req, res, next) {
  const auth = req.headers.authorization;
  if (!auth) return res.status(401).json({ error: 'Missing token' });
  const token = auth.split(' ')[1];
  try {
    const payload = jwt.verify(token, secret);
    const user = await User.findByPk(payload.id);
    if (!user) return res.status(401).json({ error: 'User not found' });
    req.user = user;
    next();
  } catch (err) {
    return res.status(401).json({ error: 'Invalid token' });
  }
}

function requireRole(role) {
  return (req, res, next) => {
    if (!req.user) return res.status(401).json({ error: 'Not authenticated' });
    if (req.user.role !== role) return res.status(403).json({ error: 'Forbidden' });
    next();
  };
}

module.exports = { authMiddleware, requireRole };
EOF

# Backend routes (auth, transactions, inventory, users, reports)
cat > backend/src/routes/auth.js <<'EOF'
const express = require('express');
const bcrypt = require('bcrypt');
const jwt = require('jsonwebtoken');
const { User } = require('../models');
const { authMiddleware } = require('../middleware/auth');
const router = express.Router();

const secret = process.env.JWT_SECRET || 'keyboard-cat';
const expiresIn = process.env.JWT_EXPIRES_IN || '7d';

router.post('/register', async (req, res) => {
  const { name, email, password, role } = req.body;
  if (!name || !email || !password) return res.status(400).json({ error: 'Missing fields' });
  try {
    const hash = await bcrypt.hash(password, 10);
    const user = await User.create({ name, email, password_hash: hash, role: role || 'staff' });
    res.json({ id: user.id, email: user.email, name: user.name });
  } catch (err) {
    res.status(400).json({ error: err.message });
  }
});

router.post('/login', async (req, res) => {
  const { email, password } = req.body;
  const user = await User.findOne({ where: { email } });
  if (!user) return res.status(401).json({ error: 'Invalid credentials' });
  const ok = await bcrypt.compare(password, user.password_hash);
  if (!ok) return res.status(401).json({ error: 'Invalid credentials' });
  const token = jwt.sign({ id: user.id, role: user.role }, secret, { expiresIn });
  res.json({ token, user: { id: user.id, name: user.name, email: user.email, role: user.role } });
});

router.get('/me', authMiddleware, (req, res) => {
  const u = req.user;
  res.json({ id: u.id, name: u.name, email: u.email, role: u.role });
});

module.exports = router;
EOF

cat > backend/src/routes/transactions.js <<'EOF'
const express = require('express');
const { Transaction } = require('../models');
const { authMiddleware } = require('../middleware/auth');
const router = express.Router();

router.get('/', authMiddleware, async (req, res) => {
  const { start, end, type } = req.query;
  const where = {};
  if (type) where.type = type;
  if (start && end) where.date = { [require('sequelize').Op.between]: [start, end] };
  const transactions = await Transaction.findAll({ where, order: [['date', 'DESC']] });
  res.json(transactions);
});

router.get('/:id', authMiddleware, async (req, res) => {
  const t = await Transaction.findByPk(req.params.id);
  if (!t) return res.status(404).json({ error: 'Not found' });
  res.json(t);
});

router.post('/', authMiddleware, async (req, res) => {
  const { date, type, amount, category, description } = req.body;
  if (!date || !type || !amount) return res.status(400).json({ error: 'Missing fields' });
  const tx = await Transaction.create({ date, type, amount, category, description, created_by: req.user.id });
  res.status(201).json(tx);
});

router.put('/:id', authMiddleware, async (req, res) => {
  const t = await Transaction.findByPk(req.params.id);
  if (!t) return res.status(404).json({ error: 'Not found' });
  await t.update(req.body);
  res.json(t);
});

router.delete('/:id', authMiddleware, async (req, res) => {
  const t = await Transaction.findByPk(req.params.id);
  if (!t) return res.status(404).json({ error: 'Not found' });
  await t.destroy();
  res.json({ ok: true });
});

module.exports = router;
EOF

cat > backend/src/routes/inventory.js <<'EOF'
const express = require('express');
const { InventoryItem } = require('../models');
const { authMiddleware } = require('../middleware/auth');
const router = express.Router();

router.get('/', authMiddleware, async (req, res) => {
  const items = await InventoryItem.findAll({ order: [['name', 'ASC']] });
  res.json(items);
});

router.get('/value', authMiddleware, async (req, res) => {
  const items = await InventoryItem.findAll();
  const total = items.reduce((acc, it) => acc + (parseFloat(it.unit_cost) * parseFloat(it.quantity)), 0);
  res.json({ inventory_value: total });
});

router.get('/:id', authMiddleware, async (req, res) => {
  const it = await InventoryItem.findByPk(req.params.id);
  if (!it) return res.status(404).json({ error: 'Not found' });
  res.json(it);
});

router.post('/', authMiddleware, async (req, res) => {
  const { name, sku, quantity, unit_cost, unit_price } = req.body;
  const item = await InventoryItem.create({ name, sku, quantity, unit_cost, unit_price, created_by: req.user.id });
  res.status(201).json(item);
});

router.put('/:id', authMiddleware, async (req, res) => {
  const it = await InventoryItem.findByPk(req.params.id);
  if (!it) return res.status(404).json({ error: 'Not found' });
  await it.update(req.body);
  res.json(it);
});

router.delete('/:id', authMiddleware, async (req, res) => {
  const it = await InventoryItem.findByPk(req.params.id);
  if (!it) return res.status(404).json({ error: 'Not found' });
  await it.destroy();
  res.json({ ok: true });
});

module.exports = router;
EOF

cat > backend/src/routes/users.js <<'EOF'
const express = require('express');
const bcrypt = require('bcrypt');
const { User } = require('../models');
const { authMiddleware, requireRole } = require('../middleware/auth');
const router = express.Router();

router.use(authMiddleware);
router.get('/', requireRole('admin'), async (req, res) => {
  const users = await User.findAll({ attributes: { exclude: ['password_hash'] } });
  res.json(users);
});

router.post('/', requireRole('admin'), async (req, res) => {
  const { name, email, password, role } = req.body;
  const hash = await bcrypt.hash(password, 10);
  const user = await User.create({ name, email, password_hash: hash, role: role || 'staff' });
  res.status(201).json({ id: user.id, name: user.name, email: user.email, role: user.role });
});

router.put('/:id', requireRole('admin'), async (req, res) => {
  const user = await User.findByPk(req.params.id);
  if (!user) return res.status(404).json({ error: 'Not found' });
  if (req.body.password) {
    req.body.password_hash = await bcrypt.hash(req.body.password, 10);
    delete req.body.password;
  }
  await user.update(req.body);
  res.json({ id: user.id, name: user.name, email: user.email, role: user.role });
});

router.delete('/:id', requireRole('admin'), async (req, res) => {
  const user = await User.findByPk(req.params.id);
  if (!user) return res.status(404).json({ error: 'Not found' });
  await user.destroy();
  res.json({ ok: true });
});

module.exports = router;
EOF

cat > backend/src/routes/reports.js <<'EOF'
const express = require('express');
const { Transaction } = require('../models');
const { authMiddleware } = require('../middleware/auth');
const createCsvWriter = require('csv-writer').createObjectCsvStringifier;
const pdf = require('html-pdf');
const router = express.Router();

router.use(authMiddleware);

router.get('/monthly', async (req, res) => {
  const { month } = req.query;
  if (!month) return res.status(400).json({ error: 'month is required YYYY-MM' });
  const start = `${month}-01`;
  const end = new Date(month + '-01');
  end.setMonth(end.getMonth() + 1);
  const endStr = end.toISOString().slice(0,10);

  const tx = await Transaction.findAll({ where: { date: { [require('sequelize').Op.between]: [start, endStr] } }});
  const totalRevenue = tx.filter(t => t.type === 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const totalExpenses = tx.filter(t => t.type !== 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const profit = totalRevenue - totalExpenses;
  res.json({ month, totalRevenue, totalExpenses, profit, transactions: tx.length });
});

router.get('/yearly', async (req, res) => {
  const { year } = req.query;
  if (!year) return res.status(400).json({ error: 'year is required' });
  const start = `${year}-01-01`;
  const end = `${year}-12-31`;
  const tx = await Transaction.findAll({ where: { date: { [require('sequelize').Op.between]: [start, end] } }});
  const totalRevenue = tx.filter(t => t.type === 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const totalExpenses = tx.filter(t => t.type !== 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const profit = totalRevenue - totalExpenses;
  res.json({ year, totalRevenue, totalExpenses, profit, transactions: tx.length });
});

router.get('/export/csv', async (req, res) => {
  const { month } = req.query;
  if (!month) return res.status(400).json({ error: 'month required' });
  const start = `${month}-01`;
  const end = new Date(month + '-01');
  end.setMonth(end.getMonth() + 1);
  const endStr = end.toISOString().slice(0,10);
  const tx = await Transaction.findAll({ where: { date: { [require('sequelize').Op.between]: [start, endStr] } }});
  const csvWriter = createCsvWriter({
    header: [
      { id: 'id', title: 'ID' },
      { id: 'date', title: 'Date' },
      { id: 'type', title: 'Type' },
      { id: 'amount', title: 'Amount' },
      { id: 'category', title: 'Category' },
      { id: 'description', title: 'Description' }
    ]
  });
  const csv = csvWriter.stringifyRecords(tx.map(t => t.toJSON()));
  res.setHeader('Content-Type', 'text/csv');
  res.setHeader('Content-Disposition', `attachment; filename="report-${month}.csv"`);
  res.send(csv);
});

router.get('/export/pdf', async (req, res) => {
  const { month } = req.query;
  if (!month) return res.status(400).json({ error: 'month required' });
  const start = `${month}-01`;
  const end = new Date(month + '-01');
  end.setMonth(end.getMonth() + 1);
  const endStr = end.toISOString().slice(0,10);
  const tx = await Transaction.findAll({ where: { date: { [require('sequelize').Op.between]: [start, endStr] } }});
  const totalRevenue = tx.filter(t => t.type === 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const totalExpenses = tx.filter(t => t.type !== 'sale').reduce((a,b) => a + parseFloat(b.amount), 0);
  const profit = totalRevenue - totalExpenses;

  const html = \`
    <h1>Monthly Report \${month}</h1>
    <p>Total Revenue: \${totalRevenue} RWF</p>
    <p>Total Expenses: \${totalExpenses} RWF</p>
    <p>Profit: \${profit} RWF</p>
    <h2>Transactions</h2>
    <table border="1" cellpadding="4" cellspacing="0">
      <tr><th>Date</th><th>Type</th><th>Amount</th><th>Category</th><th>Description</th></tr>
      \${tx.map(t => \`<tr><td>\${t.date}</td><td>\${t.type}</td><td>\${t.amount}</td><td>\${t.category || ''}</td><td>\${t.description || ''}</td></tr>\`).join('')}
    </table>
  \`;
  pdf.create(html).toStream((err, stream) => {
    if (err) return res.status(500).json({ error: err.message });
    res.setHeader('Content-Type', 'application/pdf');
    res.setHeader('Content-Disposition', `attachment; filename="report-\${month}.pdf"`);
    stream.pipe(res);
  });
});

module.exports = router;
EOF

# Frontend files
mkdir -p frontend/src frontend/src/components frontend/src/pages
cat > frontend/package.json <<'EOF'
{
  "name": "agacube-frontend",
  "version": "1.0.0",
  "private": true,
  "scripts": {
    "dev": "vite",
    "build": "vite build",
    "preview": "vite preview"
  },
  "dependencies": {
    "axios": "^1.4.0",
    "chart.js": "^4.4.0",
    "react": "^18.2.0",
    "react-dom": "^18.2.0",
    "react-chartjs-2": "^5.2.0",
    "react-router-dom": "^6.14.1"
  },
  "devDependencies": {
    "@vitejs/plugin-react": "^3.1.0",
    "autoprefixer": "^10.4.14",
    "postcss": "^8.4.24",
    "tailwindcss": "^3.4.7",
    "vite": "^5.3.0"
  }
}
EOF

cat > frontend/index.html <<'EOF'
<!doctype html>
<html>
  <head>
    <meta charset="utf-8"/>
    <meta name="viewport" content="width=device-width,initial-scale=1.0"/>
    <title>AGACUBE REFRESHES</title>
  </head>
  <body>
    <div id="root"></div>
    <script type="module" src="/src/main.jsx"></script>
  </body>
</html>
EOF

cat > frontend/tailwind.config.js <<'EOF'
module.exports = {
  content: ['./index.html', './src/**/*.{js,jsx}'],
  darkMode: 'class',
  theme: {
    extend: {
      colors: {
        primary: '#10B981',
        card: '#111827'
      }
    }
  },
  plugins: []
};
EOF

cat > frontend/postcss.config.js <<'EOF'
module.exports = {
  plugins: {
    tailwindcss: {},
    autoprefixer: {},
  }
};
EOF

cat > frontend/src/index.css <<'EOF'
@tailwind base;
@tailwind components;
@tailwind utilities;

body {
  @apply bg-gray-900 text-gray-100;
}
.card {
  @apply bg-slate-800 rounded-xl p-6 shadow-sm;
}
EOF

cat > frontend/src/main.jsx <<'EOF'
import React from 'react';
import { createRoot } from 'react-dom/client';
import { BrowserRouter } from 'react-router-dom';
import App from './App';
import './index.css';

createRoot(document.getElementById('root')).render(
  <React.StrictMode>
    <BrowserRouter>
      <App/>
    </BrowserRouter>
  </React.StrictMode>
);
EOF

cat > frontend/src/App.jsx <<'EOF'
import React, { useState } from 'react';
import { Routes, Route, Navigate } from 'react-router-dom';
import Dashboard from './pages/Dashboard';
import Transactions from './pages/Transactions';
import Inventory from './pages/Inventory';
import Reports from './pages/Reports';
import Users from './pages/Users';
import Sidebar from './components/Sidebar';
import Topbar from './components/Topbar';

export default function App() {
  const [dark, setDark] = useState(true);
  return (
    <div className={dark ? 'dark' : ''}>
      <div className="min-h-screen flex">
        <Sidebar />
        <div className="flex-1 p-6">
          <Topbar toggleTheme={() => setDark(d => !d)} />
          <Routes>
            <Route path="/" element={<Navigate to="/dashboard" replace />} />
            <Route path="/dashboard" element={<Dashboard/>} />
            <Route path="/transactions" element={<Transactions/>} />
            <Route path="/inventory" element={<Inventory/>} />
            <Route path="/reports" element={<Reports/>} />
            <Route path="/users" element={<Users/>} />
          </Routes>
        </div>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/components/Sidebar.jsx <<'EOF'
import React from 'react';
import { NavLink } from 'react-router-dom';

export default function Sidebar() {
  const items = [
    { to: '/dashboard', label: 'Dashboard' },
    { to: '/transactions', label: 'Transactions' },
    { to: '/inventory', label: 'Inventory' },
    { to: '/reports', label: 'Financial Reports' },
    { to: '/users', label: 'Users' },
  ];
  return (
    <aside className="w-64 bg-slate-900 text-gray-100 p-6">
      <div className="mb-8">
        <div className="flex items-center gap-3">
          <div className="bg-green-500 p-2 rounded"><span className="font-bold">$</span></div>
          <div>
            <div className="text-lg font-bold">AGACUBE REFRESHES</div>
            <div className="text-sm text-gray-400">Accounting</div>
          </div>
        </div>
      </div>
      <nav className="space-y-2">
        {items.map(i => (
          <NavLink to={i.to}
            key={i.to}
            className={({isActive}) => `block px-4 py-2 rounded ${isActive ? 'bg-slate-700' : 'hover:bg-slate-800'}`}>
            {i.label}
          </NavLink>
        ))}
      </nav>
      <div className="mt-8 text-sm text-gray-400">
        System
        <div className="mt-2">
          <NavLink to="/users" className="block px-4 py-2 rounded hover:bg-slate-800">Users</NavLink>
          <NavLink to="/reports" className="block px-4 py-2 rounded hover:bg-slate-800">Settings</NavLink>
        </div>
      </div>
    </aside>
  );
}
EOF

cat > frontend/src/components/Topbar.jsx <<'EOF'
import React from 'react';

export default function Topbar({ toggleTheme }) {
  return (
    <div className="flex justify-between items-center mb-6">
      <div>
        <h1 className="text-3xl font-bold">Dashboard</h1>
        <p className="text-gray-400">Overview of your bar's financial performance</p>
      </div>
      <div className="flex items-center gap-4">
        <button onClick={toggleTheme} className="p-2 rounded bg-slate-800">
          <svg width="18" height="18" viewBox="0 0 24 24" fill="none"><path stroke="currentColor" strokeWidth="1.5" d="M12 3v1M12 20v1M4.2 4.2l.7.7M18.1 18.1l.7.7M1 12h1M22 12h1M4.2 19.8l.7-.7M18.1 5.9l.7-.7M12 6a6 6 0 100 12 6 6 0 000-12z"/></svg>
        </button>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/components/Card.jsx <<'EOF'
import React from 'react';

export default function Card({ title, amount, change, icon }) {
  const changeColor = change && change >= 0 ? 'text-green-400' : 'text-red-400';
  return (
    <div className="card">
      <div className="flex items-center justify-between">
        <div>
          <div className="text-sm text-gray-300">{title}</div>
          <div className="text-3xl font-extrabold mt-2">{amount} <span className="text-base font-medium">RWF</span></div>
          {change != null && (
            <div className={`text-sm mt-2 ${changeColor}`}>{change >= 0 ? `▲ ${change}% from last month` : `▼ ${Math.abs(change)}% from last month`}</div>
          )}
        </div>
        <div className="text-3xl text-gray-400">
          {icon}
        </div>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/components/Chart.jsx <<'EOF'
import React from 'react';
import { Bar } from 'react-chartjs-2';
import { Chart, CategoryScale, LinearScale, BarElement, Tooltip, Legend } from 'chart.js';
Chart.register(CategoryScale, LinearScale, BarElement, Tooltip, Legend);

export default function ChartCard({ data }) {
  const options = {
    responsive: true,
    plugins: { legend: { display: false } },
    scales: {
      x: { grid: { display: false }, ticks: { color: '#9CA3AF' } },
      y: { grid: { color: '#111827' }, ticks: { color: '#9CA3AF' } }
    }
  };

  const chartData = {
    labels: data.labels,
    datasets: [
      { label: 'Revenue', data: data.revenue, backgroundColor: '#10B981' },
      { label: 'Expenses', data: data.expenses, backgroundColor: '#FB7185' }
    ]
  };

  return (
    <div className="card">
      <h3 className="text-xl font-bold mb-2">Revenue vs Expenses</h3>
      <Bar data={chartData} options={options} />
    </div>
  );
}
EOF

cat > frontend/src/pages/Dashboard.jsx <<'EOF'
import React, { useState } from 'react';
import Card from '../components/Card';
import ChartCard from '../components/Chart';

export default function Dashboard(){
  const [summary] = useState({
    revenue: 12450000,
    expenses: 7850000,
    profit: 4600000,
    inventory_value: 3200000,
    revenueChange: 20.1,
    expensesChange: -5.3,
    profitChange: 15.2,
    inventoryChange: 3.5
  });
  const [chartData] = useState({
    labels: ['Jan','Feb','Mar','Apr','May','Jun'],
    revenue: [2500, 3000, 3500, 4800, 5200, 4400],
    expenses: [800, 900, 700, 1200, 1100, 1500]
  });

  return (
    <div className="space-y-6">
      <div className="grid grid-cols-4 gap-6">
        <Card title="Total Revenue" amount={summary.revenue.toLocaleString()} change={summary.revenueChange} icon="💲" />
        <Card title="Total Expenses" amount={summary.expenses.toLocaleString()} change={summary.expensesChange} icon="📉" />
        <Card title="Net Profit" amount={summary.profit.toLocaleString()} change={summary.profitChange} icon="📈" />
        <Card title="Inventory Value" amount={summary.inventory_value.toLocaleString()} change={summary.inventoryChange} icon="📦" />
      </div>

      <div className="grid grid-cols-3 gap-6">
        <div className="col-span-2">
          <ChartCard data={chartData} />
        </div>
        <div className="card">
          <h3 className="text-xl font-bold mb-2">Monthly Summary</h3>
          <div className="mt-4 space-y-4">
            <div className="flex justify-between">
              <span className="text-gray-300">Total Transactions</span>
              <span className="font-bold">156</span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-300">Average Daily Revenue</span>
              <span className="font-bold text-green-400">402,580 RWF</span>
            </div>
            <div className="flex justify-between">
              <span className="text-gray-300">Profit Margin</span>
              <span className="font-bold text-green-400">36.9%</span>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/pages/Transactions.jsx <<'EOF'
import React, { useEffect, useState } from 'react';
import axios from 'axios';

function TransactionRow({ tx, onEdit, onDelete }) {
  return (
    <tr>
      <td>{tx.date}</td>
      <td>{tx.type}</td>
      <td>{Number(tx.amount).toLocaleString()}</td>
      <td>{tx.category}</td>
      <td>{tx.description}</td>
      <td>
        <button onClick={() => onEdit(tx)} className="px-2 py-1 bg-slate-700 rounded mr-2">Edit</button>
        <button onClick={() => onDelete(tx)} className="px-2 py-1 bg-red-600 rounded">Delete</button>
      </td>
    </tr>
  );
}

export default function Transactions(){
  const [transactions, setTransactions] = useState([]);
  const [form, setForm] = useState({ date: '', type: 'sale', amount: '', category: '', description: '' });
  const [editing, setEditing] = useState(null);

  useEffect(() => {
    axios.get('/api/transactions').then(res => setTransactions(res.data)).catch(() => {
      setTransactions([
        { id: '1', date: '2024-01-05', type: 'sale', amount: '50000', category: 'Drinks', description: 'Evening sales' }
      ]);
    });
  }, []);

  function submit(e){
    e.preventDefault();
    if (editing) {
      setTransactions(txs => txs.map(t => t.id === editing.id ? {...editing, ...form} : t));
      setEditing(null);
    } else {
      const newTx = { id: Date.now().toString(), ...form };
      setTransactions(txs => [newTx, ...txs]);
    }
    setForm({ date:'', type: 'sale', amount:'', category:'', description:'' });
  }

  function startEdit(tx){
    setEditing(tx);
    setForm({ date: tx.date, type: tx.type, amount: tx.amount, category: tx.category, description: tx.description });
  }

  function deleteTx(tx){
    setTransactions(txs => txs.filter(t => t.id !== tx.id));
  }

  return (
    <div className="space-y-6">
      <div className="card">
        <h3 className="text-lg font-bold mb-4">{editing ? 'Edit Transaction' : 'Add Transaction'}</h3>
        <form onSubmit={submit} className="grid grid-cols-3 gap-4">
          <input required value={form.date} onChange={e=>setForm({...form, date:e.target.value})} type="date" className="p-2 rounded bg-slate-700" />
          <select value={form.type} onChange={e=>setForm({...form, type:e.target.value})} className="p-2 rounded bg-slate-700">
            <option value="sale">Sale</option>
            <option value="expense">Expense</option>
            <option value="purchase">Purchase</option>
          </select>
          <input required value={form.amount} onChange={e=>setForm({...form, amount:e.target.value})} placeholder="Amount" className="p-2 rounded bg-slate-700" />
          <input value={form.category} onChange={e=>setForm({...form, category:e.target.value})} placeholder="Category" className="p-2 rounded bg-slate-700 col-span-2" />
          <input value={form.description} onChange={e=>setForm({...form, description:e.target.value})} placeholder="Description" className="p-2 rounded bg-slate-700 col-span-3" />
          <div className="col-span-3 text-right">
            <button type="submit" className="px-4 py-2 bg-green-500 rounded">{editing ? 'Save' : 'Add'}</button>
          </div>
        </form>
      </div>

      <div className="card">
        <h3 className="text-lg font-bold mb-4">Transactions</h3>
        <div className="overflow-x-auto">
          <table className="w-full text-left">
            <thead className="text-gray-400">
              <tr><th>Date</th><th>Type</th><th>Amount</th><th>Category</th><th>Description</th><th>Actions</th></tr>
            </thead>
            <tbody>
              {transactions.map(tx => <TransactionRow key={tx.id} tx={tx} onEdit={startEdit} onDelete={deleteTx} />)}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/pages/Inventory.jsx <<'EOF'
import React, { useState, useEffect } from 'react';
import axios from 'axios';

export default function Inventory(){
  const [items, setItems] = useState([]);
  const [form, setForm] = useState({ name:'', sku:'', quantity:0, unit_cost:0, unit_price:0 });
  const [editing, setEditing] = useState(null);

  useEffect(() => {
    axios.get('/api/inventory').then(res => setItems(res.data)).catch(() => {
      setItems([
        { id: '1', name: 'Beer Bottle', sku: 'B-001', quantity: 120, unit_cost: 500.00, unit_price: 1200.00 }
      ]);
    });
  }, []);

  function submit(e){
    e.preventDefault();
    if (editing) {
      setItems(list => list.map(i => i.id === editing.id ? {...i, ...form} : i));
      setEditing(null);
    } else {
      const newIt = { id: Date.now().toString(), ...form };
      setItems(list => [newIt, ...list]);
    }
    setForm({ name:'', sku:'', quantity:0, unit_cost:0, unit_price:0 });
  }

  function removeItem(it) {
    setItems(list => list.filter(x => x.id !== it.id));
  }

  return (
    <div className="space-y-6">
      <div className="card">
        <h3 className="text-lg font-bold mb-4">{editing ? 'Edit Item' : 'Add Inventory Item'}</h3>
        <form onSubmit={submit} className="grid grid-cols-3 gap-4">
          <input required value={form.name} onChange={e=>setForm({...form, name:e.target.value})} placeholder="Name" className="p-2 rounded bg-slate-700 col-span-1" />
          <input value={form.sku} onChange={e=>setForm({...form, sku:e.target.value})} placeholder="SKU" className="p-2 rounded bg-slate-700 col-span-1" />
          <input type="number" value={form.quantity} onChange={e=>setForm({...form, quantity:e.target.value})} placeholder="Quantity" className="p-2 rounded bg-slate-700 col-span-1" />
          <input type="number" value={form.unit_cost} onChange={e=>setForm({...form, unit_cost:e.target.value})} placeholder="Unit Cost" className="p-2 rounded bg-slate-700" />
          <input type="number" value={form.unit_price} onChange={e=>setForm({...form, unit_price:e.target.value})} placeholder="Unit Price" className="p-2 rounded bg-slate-700" />
          <div className="col-span-3 text-right">
            <button className="px-4 py-2 bg-green-500 rounded" type="submit">{editing ? 'Save' : 'Add'}</button>
          </div>
        </form>
      </div>

      <div className="card">
        <h3 className="text-lg font-bold mb-4">Inventory Items</h3>
        <table className="w-full">
          <thead className="text-gray-400"><tr><th>Name</th><th>SKU</th><th>Qty</th><th>Unit Cost</th><th>Unit Price</th><th></th></tr></thead>
          <tbody>
            {items.map(it => (
              <tr key={it.id}>
                <td>{it.name}</td>
                <td>{it.sku}</td>
                <td>{it.quantity}</td>
                <td>{it.unit_cost}</td>
                <td>{it.unit_price}</td>
                <td>
                  <button onClick={() => { setEditing(it); setForm(it); }} className="px-2 py-1 bg-slate-700 rounded mr-2">Edit</button>
                  <button onClick={() => removeItem(it)} className="px-2 py-1 bg-red-600 rounded">Delete</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/pages/Reports.jsx <<'EOF'
import React from 'react';

export default function Reports(){
  return (
    <div className="space-y-6">
      <div className="card">
        <h3 className="text-lg font-bold">Financial Reports</h3>
        <p className="text-gray-400">Export monthly or yearly summaries as CSV or PDF.</p>
        <div className="mt-4 flex gap-3">
          <button className="px-4 py-2 bg-green-500 rounded">Export CSV</button>
          <button className="px-4 py-2 bg-blue-500 rounded">Export PDF</button>
        </div>
      </div>
    </div>
  );
}
EOF

cat > frontend/src/pages/Users.jsx <<'EOF'
import React, { useState } from 'react';

export default function Users(){
  const [users, setUsers] = useState([
    { id: '1', name: 'Admin User', email: 'admin@example.com', role: 'admin' },
    { id: '2', name: 'Staff Member', email: 'staff@example.com', role: 'staff' }
  ]);
  return (
    <div className="space-y-6">
      <div className="card">
        <h3 className="text-lg font-bold mb-4">Users</h3>
        <table className="w-full">
          <thead className="text-gray-400"><tr><th>Name</th><th>Email</th><th>Role</th><th></th></tr></thead>
          <tbody>
            {users.map(u => (
              <tr key={u.id}>
                <td>{u.name}</td>
                <td>{u.email}</td>
                <td>{u.role}</td>
                <td>
                  <button className="px-2 py-1 bg-slate-700 rounded mr-2">Edit</button>
                  <button className="px-2 py-1 bg-red-600 rounded">Delete</button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
    </div>
  );
}
EOF

echo "==> Files created."

cat > frontend/README.md <<'EOF'
Frontend (React + Vite + Tailwind)

Run:
cd frontend
npm install
npm run dev

Note: For development, you might want to configure a proxy or set VITE_API_BASE_URL to the backend URL.
EOF

cat > backend/README.md <<'EOF'
Backend (Node.js + Express + Sequelize)

Run:
cd backend
npm install
# copy .env.example to .env and update DATABASE_URL and JWT_SECRET
npm run dev

If using docker-compose, the service will pick up DATABASE_URL from environment.
EOF

echo "==> Scaffold complete. Next steps printed below."

cat <<'EOF'

NEXT STEPS (local push & PR):

1) Install dependencies:
   cd backend
   npm install
   cd ../frontend
   npm install

2) Create an .env file for backend (copy .env.example). Example:
   cp backend/.env.example backend/.env
   # edit backend/.env if needed

3) Run with docker-compose (recommended):
   docker-compose up --build

4) Commit and push:
   git add .
   git commit -m "chore: add Agacube Refreshes scaffold (backend + frontend + docker-compose)"
   git push -u origin feature/agacube-refreshes-init

5) Create a PR via GitHub web UI or CLI:
   gh pr create --fill --title "Add Agacube Refreshes scaffold" --body "Adds backend, frontend, docker-compose and DB schema" --base main --head feature/agacube-refreshes-init

REMINDER: Revoke any PATs you posted publicly.

If you want, I can also:
- Provide a ZIP file content (I can output a tar command to generate a ZIP locally),
- Provide a docker-compose improvement or sample env files,
- Walk you through any specific step.

EOF

echo "==> Done."
EOF
