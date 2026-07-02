const express = require('express');
const router = express.Router();
const { authenticate } = require('../middleware/auth');
const { analyzeSpending, chatWithMoney, categorizeExpense, analyzeReceipt } = require('../controllers/aiController');
const {
  getAiDashboard, getAiInsights, getAiForecast, getAiGoals,
  getAiFamily, getAiTrips, getAiInvestments, getAiEmergencyFund,
} = require('../controllers/aiCoachController');

// Existing AI endpoints
router.post('/analyze', authenticate, analyzeSpending);
router.post('/chat', authenticate, chatWithMoney);
router.post('/categorize', authenticate, categorizeExpense);
router.post('/receipt', authenticate, analyzeReceipt);

// AI Coach endpoints
router.get('/dashboard', authenticate, getAiDashboard);
router.get('/insights', authenticate, getAiInsights);
router.get('/forecast', authenticate, getAiForecast);
router.get('/goals', authenticate, getAiGoals);
router.get('/family', authenticate, getAiFamily);
router.get('/trips', authenticate, getAiTrips);
router.get('/investments', authenticate, getAiInvestments);
router.get('/emergency-fund', authenticate, getAiEmergencyFund);

module.exports = router;
