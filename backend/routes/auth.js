const express = require('express');
const router = express.Router();
const { register, login, googleLogin, checkUserId, searchUsers, getProfile, updateProfile, deleteAccount } = require('../controllers/authController');
const { authenticate } = require('../middleware/auth');

router.post('/register', register);
router.post('/login', login);
router.post('/google', googleLogin);
router.get('/check-user-id', checkUserId);
router.get('/search-users', authenticate, searchUsers);
router.get('/profile', authenticate, getProfile);
router.put('/profile', authenticate, updateProfile);
router.post('/delete-account', authenticate, deleteAccount);

module.exports = router;
