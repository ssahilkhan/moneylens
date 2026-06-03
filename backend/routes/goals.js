const express = require('express');
const router = express.Router();
const { getGoals, addGoal, updateGoal, deleteGoal } = require('../controllers/goalController');
const { authenticate } = require('../middleware/auth');

router.get('/', authenticate, getGoals);
router.post('/', authenticate, addGoal);
router.put('/:id', authenticate, updateGoal);
router.delete('/:id', authenticate, deleteGoal);

module.exports = router;
