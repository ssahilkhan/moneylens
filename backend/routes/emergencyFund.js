const express = require('express');
const router = express.Router();
const { authenticate } = require('../middleware/auth');
const { getEmergencyFund, saveEmergencyFund, contributeToFund } = require('../controllers/emergencyFundController');

router.get('/', authenticate, getEmergencyFund);
router.post('/', authenticate, saveEmergencyFund);
router.post('/contribute', authenticate, contributeToFund);

module.exports = router;
