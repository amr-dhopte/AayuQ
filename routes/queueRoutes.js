const express = require('express');
const router = express.Router();
const { joinQueue, getQueueStatus } = require('../controllers/queuecontroller');

// Routes ko controller functions se map kar rahe hain
router.post('/join', joinQueue);
router.get('/status/:doctorId', getQueueStatus);

module.exports = router;