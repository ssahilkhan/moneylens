const express = require('express');
const router = express.Router();
const { authenticate } = require('../middleware/auth');
const {
  getIncomeEntries, addIncomeEntry, deleteIncomeEntry, getIncomeSummary,
  getIncomeProfile, saveIncomeProfile,
  getIncomeSources, addIncomeSource, updateIncomeSource, deleteIncomeSource,
  getSalaryHistory, addSalaryRecord, deleteSalaryRecord,
  getIncomeTransactions, addIncomeTransaction, updateIncomeTransaction, deleteIncomeTransaction,
  getIncomeDashboard, getDailyProfitView, getIncomeAnalytics,
  addPromotionRecord, deletePromotionRecord,
  getIncomeForecast, getIncomeReports, getIncomeInsights,
} = require('../controllers/incomeController');

// Legacy income_entries endpoints (now backed by income_transactions)
router.get('/', authenticate, getIncomeEntries);
router.post('/', authenticate, addIncomeEntry);
router.delete('/:id', authenticate, deleteIncomeEntry);
router.get('/summary', authenticate, getIncomeSummary);

// Profile
router.get('/profile', authenticate, getIncomeProfile);
router.post('/profile', authenticate, saveIncomeProfile);

// Sources
router.get('/sources', authenticate, getIncomeSources);
router.post('/sources', authenticate, addIncomeSource);
router.put('/sources/:id', authenticate, updateIncomeSource);
router.delete('/sources/:id', authenticate, deleteIncomeSource);

// Salary
router.get('/salary', authenticate, getSalaryHistory);
router.post('/salary', authenticate, addSalaryRecord);
router.put('/salary/:id', authenticate, addSalaryRecord);
router.delete('/salary/:id', authenticate, deleteSalaryRecord);

// Promotions
router.get('/promotions', authenticate, getSalaryHistory);
router.post('/promotions', authenticate, addPromotionRecord);
router.delete('/promotions/:id', authenticate, deletePromotionRecord);

// Transactions (Single Source of Truth)
router.get('/transactions', authenticate, getIncomeTransactions);
router.post('/transactions', authenticate, addIncomeTransaction);
router.put('/transactions/:id', authenticate, updateIncomeTransaction);
router.delete('/transactions/:id', authenticate, deleteIncomeTransaction);

// Dashboard & Analytics
router.get('/dashboard', authenticate, getIncomeDashboard);
router.get('/daily-profit', authenticate, getDailyProfitView);
router.get('/analytics', authenticate, getIncomeAnalytics);

// Forecasting
router.get('/forecast', authenticate, getIncomeForecast);

// Reports Data
router.get('/reports', authenticate, getIncomeReports);

// AI Insights
router.get('/insights', authenticate, getIncomeInsights);

module.exports = router;
