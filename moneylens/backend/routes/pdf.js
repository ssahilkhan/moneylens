const express = require('express');
const router = express.Router();
const pdfService = require('../services/pdfService');

function streamPDF(doc, res, filename) {
  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);
  doc.pipe(res);
}

// GET /api/pdf/monthly-expense?userId=xxx&year=2024&month=1
router.get('/monthly-expense', async (req, res) => {
  try {
    const { userId, year, month } = req.query;
    if (!userId || !year || !month) return res.status(400).json({ error: 'userId, year, and month are required' });
    const doc = await pdfService.monthlyExpenseReport(userId, parseInt(year), parseInt(month));
    streamPDF(doc, res, `monthly-expense-${year}-${month}.pdf`);
  } catch (err) {
    console.error('PDF monthly-expense error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/income-statement?userId=xxx&year=2024&month=1
router.get('/income-statement', async (req, res) => {
  try {
    const { userId, year, month } = req.query;
    if (!userId || !year || !month) return res.status(400).json({ error: 'userId, year, and month are required' });
    const doc = await pdfService.incomeStatement(userId, parseInt(year), parseInt(month));
    streamPDF(doc, res, `income-statement-${year}-${month}.pdf`);
  } catch (err) {
    console.error('PDF income-statement error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/investment-portfolio?userId=xxx
router.get('/investment-portfolio', async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId) return res.status(400).json({ error: 'userId is required' });
    const doc = await pdfService.investmentPortfolioSummary(userId);
    streamPDF(doc, res, 'investment-portfolio.pdf');
  } catch (err) {
    console.error('PDF investment-portfolio error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/goal-progress?userId=xxx&goalId=xxx
router.get('/goal-progress', async (req, res) => {
  try {
    const { userId, goalId } = req.query;
    if (!userId || !goalId) return res.status(400).json({ error: 'userId and goalId are required' });
    const doc = await pdfService.goalProgressReport(userId, goalId);
    streamPDF(doc, res, `goal-progress-${goalId}.pdf`);
  } catch (err) {
    console.error('PDF goal-progress error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/trip-expense?userId=xxx&tripId=xxx
router.get('/trip-expense', async (req, res) => {
  try {
    const { userId, tripId } = req.query;
    if (!userId || !tripId) return res.status(400).json({ error: 'userId and tripId are required' });
    const doc = await pdfService.tripExpenseSummary(userId, tripId);
    streamPDF(doc, res, `trip-expense-${tripId}.pdf`);
  } catch (err) {
    console.error('PDF trip-expense error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/family-spending?userId=xxx
router.get('/family-spending', async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId) return res.status(400).json({ error: 'userId is required' });
    const doc = await pdfService.familySpendingReport(userId);
    streamPDF(doc, res, 'family-spending.pdf');
  } catch (err) {
    console.error('PDF family-spending error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/annual-financial?userId=xxx&year=2024
router.get('/annual-financial', async (req, res) => {
  try {
    const { userId, year } = req.query;
    if (!userId || !year) return res.status(400).json({ error: 'userId and year are required' });
    const doc = await pdfService.annualFinancialReport(userId, parseInt(year));
    streamPDF(doc, res, `annual-financial-${year}.pdf`);
  } catch (err) {
    console.error('PDF annual-financial error:', err);
    res.status(500).json({ error: err.message });
  }
});

// GET /api/pdf/emergency-fund?userId=xxx
router.get('/emergency-fund', async (req, res) => {
  try {
    const { userId } = req.query;
    if (!userId) return res.status(400).json({ error: 'userId is required' });
    const doc = await pdfService.emergencyFundReport(userId);
    streamPDF(doc, res, 'emergency-fund.pdf');
  } catch (err) {
    console.error('PDF emergency-fund error:', err);
    res.status(500).json({ error: err.message });
  }
});

module.exports = router;
