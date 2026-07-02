const express = require('express');
const router = express.Router();
const {
  getFamilyMembers, addFamilyMember, updateFamilyMember, deleteFamilyMember, getFamilyMemberById,
  getFamilyDashboard,
  getFamilyAnalytics,
  getSharedExpenses, addSharedExpense, updateSharedExpense, deleteSharedExpense,
  getSharedIncome, addSharedIncome, updateSharedIncome, deleteSharedIncome,
  getFamilyGoals, addFamilyGoal, updateFamilyGoal, deleteFamilyGoal, addGoalContribution,
  getFamilyTimeline,
  getFamilyAIInsights,
  getFamilyReports, generateFamilyReport,
} = require('../controllers/familyController');
const { authenticate } = require('../middleware/auth');

// Members
router.get('/members', authenticate, getFamilyMembers);
router.post('/members', authenticate, addFamilyMember);
router.put('/members/:id', authenticate, updateFamilyMember);
router.delete('/members/:id', authenticate, deleteFamilyMember);
router.get('/members/:id', authenticate, getFamilyMemberById);

// Dashboard
router.get('/dashboard', authenticate, getFamilyDashboard);

// Analytics
router.get('/analytics', authenticate, getFamilyAnalytics);

// Shared Expenses
router.get('/shared-expenses', authenticate, getSharedExpenses);
router.post('/shared-expenses', authenticate, addSharedExpense);
router.put('/shared-expenses/:id', authenticate, updateSharedExpense);
router.delete('/shared-expenses/:id', authenticate, deleteSharedExpense);

// Shared Income
router.get('/shared-income', authenticate, getSharedIncome);
router.post('/shared-income', authenticate, addSharedIncome);
router.put('/shared-income/:id', authenticate, updateSharedIncome);
router.delete('/shared-income/:id', authenticate, deleteSharedIncome);

// Family Goals
router.get('/goals', authenticate, getFamilyGoals);
router.post('/goals', authenticate, addFamilyGoal);
router.put('/goals/:id', authenticate, updateFamilyGoal);
router.delete('/goals/:id', authenticate, deleteFamilyGoal);
router.post('/goals/contributions', authenticate, addGoalContribution);

// Timeline
router.get('/timeline', authenticate, getFamilyTimeline);

// AI Insights
router.get('/ai-insights', authenticate, getFamilyAIInsights);

// Reports
router.get('/reports', authenticate, getFamilyReports);
router.post('/reports', authenticate, generateFamilyReport);

module.exports = router;
