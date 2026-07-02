const express = require('express');
const router = express.Router();
const {
  getTrips, getTrip, addTrip, updateTrip, deleteTrip,
  getMembers, addMember, updateMember, deleteMember,
  getExpenses, addExpense, updateExpense, deleteExpense,
  shareTrip, unshareTrip, getSettlements,
  setFundReceiver, getFundReceiver,
  addContribution, getContributions, updateContribution, deleteContribution,
  sendInvitation, respondToInvitation, getTripInvitations, getMyInvitations, cancelInvitation,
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
router.put('/expenses/:id', authenticate, updateExpense);
router.delete('/expenses/:id', authenticate, deleteExpense);

router.get('/:tripId/settlements', authenticate, getSettlements);

router.put('/:tripId/fund-receiver', authenticate, setFundReceiver);
router.get('/:tripId/fund-receiver', authenticate, getFundReceiver);

router.get('/:tripId/contributions', authenticate, getContributions);
router.post('/:tripId/contributions', authenticate, addContribution);
router.put('/contributions/:id', authenticate, updateContribution);
router.delete('/contributions/:id', authenticate, deleteContribution);

router.post('/:tripId/share', authenticate, shareTrip);
router.delete('/:tripId/share/:userId', authenticate, unshareTrip);

// Invitation routes
router.get('/invitations/mine', authenticate, getMyInvitations);
router.post('/:tripId/invitations', authenticate, sendInvitation);
router.get('/:tripId/invitations', authenticate, getTripInvitations);
router.put('/invitations/:invitationId', authenticate, respondToInvitation);
router.delete('/invitations/:invitationId', authenticate, cancelInvitation);

module.exports = router;
