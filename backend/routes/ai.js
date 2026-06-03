const express = require('express');
const router = express.Router();
const { analyzeSpending, chatWithMoney, categorizeExpense, analyzeReceipt } = require('../controllers/aiController');
const { authenticate } = require('../middleware/auth');

router.post('/analyze', authenticate, analyzeSpending);
router.post('/chat', authenticate, chatWithMoney);
router.post('/categorize', authenticate, categorizeExpense);
router.post('/receipt', authenticate, analyzeReceipt);

module.exports = router;
