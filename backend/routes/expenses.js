const express = require('express');
const router = express.Router();
const { getExpenses, getExpensesByMonth, addExpense, updateExpense, deleteExpense } = require('../controllers/expenseController');
const { authenticate } = require('../middleware/auth');

router.get('/', authenticate, getExpenses);
router.get('/month/:year/:month', authenticate, getExpensesByMonth);
router.post('/', authenticate, addExpense);
router.put('/:id', authenticate, updateExpense);
router.delete('/:id', authenticate, deleteExpense);

module.exports = router;
