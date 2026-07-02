const express = require('express');
const router = express.Router();
const {
  getCalendar, getDailyExpenses, getMonthlyTrend,
  getCategoryAnalytics, getMonthComparison, getTopSpendingInsights,
  getFamilySpending, getFamilyMemberDetail, searchExpenses,
  getOverview, getCalendarV2, getExpensesAnalytics,
  getIncomeAnalytics, getFamilyAnalytics, getAiInsights,
} = require('../controllers/analyticsController');
const { authenticate } = require('../middleware/auth');

// Legacy analytics
router.get('/calendar/:year/:month', authenticate, getCalendar);
router.get('/daily/:year/:month/:day', authenticate, getDailyExpenses);
router.get('/trends/:year', authenticate, getMonthlyTrend);
router.get('/categories/:year/:month', authenticate, getCategoryAnalytics);
router.get('/categories', authenticate, getCategoryAnalytics);
router.get('/comparison', authenticate, getMonthComparison);
router.get('/insights/:year/:month', authenticate, getTopSpendingInsights);
router.get('/family/:year/:month', authenticate, getFamilySpending);
router.get('/family/:memberId/:year/:month', authenticate, getFamilyMemberDetail);
router.get('/search', authenticate, searchExpenses);

// Insights 2.0 endpoints
router.get('/overview', authenticate, getOverview);
router.get('/calendar', authenticate, getCalendarV2);
router.get('/expenses', authenticate, getExpensesAnalytics);
router.get('/income', authenticate, getIncomeAnalytics);
router.get('/family', authenticate, getFamilyAnalytics);
router.get('/ai-insights', authenticate, getAiInsights);

module.exports = router;
