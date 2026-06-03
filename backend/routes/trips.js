const express = require('express');
const router = express.Router();
const {
  getTrips, getTrip, addTrip, updateTrip, deleteTrip,
  getMembers, addMember, updateMember, deleteMember,
  getExpenses, addExpense, deleteExpense,
  shareTrip, unshareTrip, getSettlements,
} = require('../controllers/tripController');
const { authenticate } = require('../middleware/auth');

router.get('/', authenticate, getTrips);
router.get('/:id', authenticate, getTrip);
router.post('/', authenticate, addTrip);
router.put('/:id', authenticate, updateTrip);
router.delete('/:id', authenticate, deleteTrip);

router.get('/:tripId/members', authenticate, getMembers);
router.post('/:tripId/members', authenticate, addMember);
router.put('/members/:id', authenticate, updateMember);
router.delete('/members/:id', authenticate, deleteMember);

router.get('/:tripId/expenses', authenticate, getExpenses);
router.post('/:tripId/expenses', authenticate, addExpense);
router.delete('/expenses/:id', authenticate, deleteExpense);

router.get('/:tripId/settlements', authenticate, getSettlements);

router.post('/:tripId/share', authenticate, shareTrip);
router.delete('/:tripId/share/:userId', authenticate, unshareTrip);

module.exports = router;
