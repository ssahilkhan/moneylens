const express = require('express');
const router = express.Router();
const { getInvestments, addInvestment, updateInvestment, deleteInvestment } = require('../controllers/investmentController');
const { authenticate } = require('../middleware/auth');

router.get('/', authenticate, getInvestments);
router.post('/', authenticate, addInvestment);
router.put('/:id', authenticate, updateInvestment);
router.delete('/:id', authenticate, deleteInvestment);

module.exports = router;
