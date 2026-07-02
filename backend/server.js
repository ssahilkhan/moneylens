require('dotenv').config();
const express = require('express');
const cors = require('cors');
const morgan = require('morgan');

const { initDb } = require('./config/database');

const authRoutes = require('./routes/auth');
const expenseRoutes = require('./routes/expenses');
const goalRoutes = require('./routes/goals');
const investmentRoutes = require('./routes/investments');
const aiRoutes = require('./routes/ai');
const tripRoutes = require('./routes/trips');
const analyticsRoutes = require('./routes/analytics');
const familyRoutes = require('./routes/family');
const pdfRoutes = require('./routes/pdf');
const incomeRoutes = require('./routes/income');
const emergencyFundRoutes = require('./routes/emergencyFund');
const notificationRoutes = require('./routes/notifications');
const chatRoutes = require('./routes/chat');
const lifeRoutes = require('./routes/life');


const app = express();
const PORT = process.env.PORT || 3000;

app.use(cors());
app.use(morgan('dev'));
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

app.use('/api/auth', authRoutes);
app.use('/api/expenses', expenseRoutes);
app.use('/api/goals', goalRoutes);
app.use('/api/investments', investmentRoutes);
app.use('/api/ai', aiRoutes);
app.use('/api/trips', tripRoutes);
app.use('/api/analytics', analyticsRoutes);
app.use('/api/family', familyRoutes);
app.use('/api/pdf', pdfRoutes);
app.use('/api/income', incomeRoutes);
app.use('/api/emergency-fund', emergencyFundRoutes);
app.use('/api/notifications', notificationRoutes);
app.use('/api/chat', chatRoutes);
app.use('/api/life', lifeRoutes);

app.get('/api/health', (req, res) => {
  res.json({ status: 'ok', message: 'MoneyLens API is running' });
});

app.get('/', (req, res) => {
  res.json({ message: 'MoneyLens API' });
});

app.use((err, req, res, next) => {
  console.error(err.stack);
  res.status(500).json({ error: 'Something went wrong!' });
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(`MoneyLens API running on port ${PORT}`);
});

initDb().catch(err => console.error('Database init failed:', err.message));
