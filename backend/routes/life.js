const express = require('express');
const router = express.Router();
const { authenticate } = require('../middleware/auth');
const life = require('../services/lifeService');

router.get('/timeline', authenticate, async (req, res) => {
  try {
    const { year } = req.query;
    const data = await life.getTimeline(req.userId, { year: year ? parseInt(year) : undefined });
    res.json(data);
  } catch (err) {
    console.error('Timeline error:', err);
    res.status(500).json({ error: 'Failed to load timeline' });
  }
});

router.get('/journey', authenticate, async (req, res) => {
  try {
    const data = await life.getJourney(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Journey error:', err);
    res.status(500).json({ error: 'Failed to load journey' });
  }
});

router.get('/achievements', authenticate, async (req, res) => {
  try {
    const data = await life.getAchievements(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Achievements error:', err);
    res.status(500).json({ error: 'Failed to load achievements' });
  }
});

router.get('/wrapped', authenticate, async (req, res) => {
  try {
    const { year } = req.query;
    const data = await life.getWrapped(req.userId, year ? parseInt(year) : undefined);
    res.json(data);
  } catch (err) {
    console.error('Wrapped error:', err);
    res.status(500).json({ error: 'Failed to load wrapped' });
  }
});

router.get('/identity', authenticate, async (req, res) => {
  try {
    const data = await life.getIdentity(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Identity error:', err);
    res.status(500).json({ error: 'Failed to load identity' });
  }
});

router.get('/future-letter', authenticate, async (req, res) => {
  try {
    const existing = await life.getFutureLetter(req.userId);
    if (existing) return res.json(existing);
    const data = await life.generateFutureLetter(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Future letter error:', err);
    res.status(500).json({ error: 'Failed to load future letter' });
  }
});

router.post('/future-letter/generate', authenticate, async (req, res) => {
  try {
    const data = await life.generateFutureLetter(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Generate future letter error:', err);
    res.status(500).json({ error: 'Failed to generate future letter' });
  }
});

router.get('/memories', authenticate, async (req, res) => {
  try {
    const data = await life.getFinancialMemories(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Memories error:', err);
    res.status(500).json({ error: 'Failed to load memories' });
  }
});

router.post('/memories', authenticate, async (req, res) => {
  try {
    const memory = await life.createMemory(req.userId, req.body);
    res.json(memory);
  } catch (err) {
    console.error('Create memory error:', err);
    res.status(500).json({ error: 'Failed to create memory' });
  }
});

router.get('/events', authenticate, async (req, res) => {
  try {
    const data = await life.getTimelineEvents(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Life events error:', err);
    res.status(500).json({ error: 'Failed to load life events' });
  }
});

router.post('/events', authenticate, async (req, res) => {
  try {
    const event = await life.createLifeEvent(req.userId, req.body);
    res.json(event);
  } catch (err) {
    console.error('Create life event error:', err);
    res.status(500).json({ error: 'Failed to create life event' });
  }
});

router.get('/dreams', authenticate, async (req, res) => {
  try {
    const data = await life.getDreams(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Dreams error:', err);
    res.status(500).json({ error: 'Failed to load dreams' });
  }
});

router.post('/dreams', authenticate, async (req, res) => {
  try {
    const dream = await life.createDream(req.userId, req.body);
    res.status(201).json(dream);
  } catch (err) {
    console.error('Create dream error:', err);
    res.status(500).json({ error: 'Failed to create dream' });
  }
});

router.put('/dreams/:id', authenticate, async (req, res) => {
  try {
    const dream = await life.updateDream(req.userId, req.params.id, req.body);
    if (!dream) return res.status(404).json({ error: 'Dream not found' });
    res.json(dream);
  } catch (err) {
    console.error('Update dream error:', err);
    res.status(500).json({ error: 'Failed to update dream' });
  }
});

router.delete('/dreams/:id', authenticate, async (req, res) => {
  try {
    await life.deleteDream(req.userId, req.params.id);
    res.json({ success: true });
  } catch (err) {
    console.error('Delete dream error:', err);
    res.status(500).json({ error: 'Failed to delete dream' });
  }
});

router.get('/challenges', authenticate, async (req, res) => {
  try {
    const data = await life.getChallenges(req.userId);
    res.json(data);
  } catch (err) {
    console.error('Challenges error:', err);
    res.status(500).json({ error: 'Failed to load challenges' });
  }
});

router.post('/challenges/join', authenticate, async (req, res) => {
  try {
    const challenge = await life.joinChallenge(req.userId, req.body);
    res.json(challenge);
  } catch (err) {
    console.error('Join challenge error:', err);
    res.status(500).json({ error: 'Failed to join challenge' });
  }
});

router.put('/challenges/:id/progress', authenticate, async (req, res) => {
  try {
    const { progress } = req.body;
    const challenge = await life.updateChallengeProgress(req.userId, req.params.id, progress);
    if (!challenge) return res.status(404).json({ error: 'Challenge not found' });
    res.json(challenge);
  } catch (err) {
    console.error('Challenge progress error:', err);
    res.status(500).json({ error: 'Failed to update progress' });
  }
});

module.exports = router;
