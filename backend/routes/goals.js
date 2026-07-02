const express = require('express');
const router = express.Router();
const { getGoals, addGoal, updateGoal, deleteGoal, contributeToGoal, getGoalContributions, getGoalSummary } = require('../controllers/goalController');
const { authenticate } = require('../middleware/auth');

router.get('/', authenticate, getGoals);
router.post('/', authenticate, addGoal);
router.put('/:id', authenticate, updateGoal);
router.delete('/:id', authenticate, deleteGoal);
router.post('/:id/contribute', authenticate, contributeToGoal);
router.get('/:id/contributions', authenticate, getGoalContributions);
router.get('/summary', authenticate, getGoalSummary);

module.exports = router;