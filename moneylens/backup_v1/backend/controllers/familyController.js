const { pool } = require('../config/database');

const getFamilyMembers = async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT * FROM family_members WHERE user_id = $1 ORDER BY created_at DESC',
      [req.userId]
    );
    res.json({ family_members: result.rows });
  } catch (err) {
    console.error('Get family members error:', err);
    res.status(500).json({ error: 'Failed to fetch family members' });
  }
};

const addFamilyMember = async (req, res) => {
  try {
    const { name, relationship, profile_picture, birthday, notes } = req.body;
    if (!name || !relationship) {
      return res.status(400).json({ error: 'Name and relationship required' });
    }
    const result = await pool.query(
      `INSERT INTO family_members (user_id, name, relationship, profile_picture, birthday, notes)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
      [req.userId, name, relationship, profile_picture || null, birthday || null, notes || null]
    );
    res.status(201).json({ family_member: result.rows[0] });
  } catch (err) {
    console.error('Add family member error:', err);
    res.status(500).json({ error: 'Failed to add family member' });
  }
};

const updateFamilyMember = async (req, res) => {
  try {
    const { id } = req.params;
    const { name, relationship, profile_picture, birthday, notes } = req.body;
    const result = await pool.query(
      `UPDATE family_members SET
        name = COALESCE($1, name),
        relationship = COALESCE($2, relationship),
        profile_picture = COALESCE($3, profile_picture),
        birthday = COALESCE($4, birthday),
        notes = COALESCE($5, notes)
       WHERE id = $6 AND user_id = $7 RETURNING *`,
      [name, relationship, profile_picture, birthday, notes, id, req.userId]
    );
    if (result.rows.length === 0) {
      return res.status(404).json({ error: 'Family member not found' });
    }
    res.json({ family_member: result.rows[0] });
  } catch (err) {
    console.error('Update family member error:', err);
    res.status(500).json({ error: 'Failed to update family member' });
  }
};

const deleteFamilyMember = async (req, res) => {
  try {
    const { id } = req.params;
    await pool.query(
      'DELETE FROM family_members WHERE id = $1 AND user_id = $2',
      [id, req.userId]
    );
    res.json({ message: 'Family member deleted' });
  } catch (err) {
    console.error('Delete family member error:', err);
    res.status(500).json({ error: 'Failed to delete family member' });
  }
};

module.exports = { getFamilyMembers, addFamilyMember, updateFamilyMember, deleteFamilyMember };
