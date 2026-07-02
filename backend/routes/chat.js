const express = require('express');
const router = express.Router();
const { getSessions, createSession, updateSession, deleteSession, getMessages, addMessage } = require('../controllers/chatController');
const { authenticate } = require('../middleware/auth');

router.get('/sessions', authenticate, getSessions);
router.post('/sessions', authenticate, createSession);
router.put('/sessions/:id', authenticate, updateSession);
router.delete('/sessions/:id', authenticate, deleteSession);

router.get('/sessions/:sessionId/messages', authenticate, getMessages);
router.post('/sessions/:sessionId/messages', authenticate, addMessage);

module.exports = router;
