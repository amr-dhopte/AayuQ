const Queue = require('../models/queue');
const User = require('../models/user');

// @desc    Real Token Book Karna (Database mein save hoga)
// @route   POST /api/queue/join
exports.joinQueue = async (req, res) => {
    try {
        const { doctorId, userId, patientName } = req.body;

        if (!doctorId || !userId || !patientName) {
            return res.status(400).json({ success: false, message: "Doctor ID, User ID aur Patient Name zaroori hain!" });
        }

        // Check karte hain ki kya doctor ke liye pehle se koi queue active hai
        let queue = await Queue.findOne({ doctor: doctorId });

        let nextTokenNumber = 1;

        if (queue) {
            // Agar queue pehle se hai, toh total tokens mein +1 karke naya token nikalenge
            nextTokenNumber = queue.totalTokensIssued + 1;
            
            // Active patients ki array mein naya patient push karenge
            queue.activePatients.push({
                userId,
                patientName,
                tokenNumber: nextTokenNumber,
                status: 'waiting'
            });
            
            queue.totalTokensIssued = nextTokenNumber;
            await queue.save();
        } else {
            // Agar us doctor ki pehli queue hai, toh naya document banayenge
            queue = await Queue.create({
                doctor: doctorId,
                currentToken: 1,
                totalTokensIssued: 1,
                activePatients: [{
                    userId,
                    patientName,
                    tokenNumber: 1,
                    status: 'waiting'
                }]
            });
        }

        res.status(201).json({
            success: true,
            message: "🎉 Real Token Booked in Database!",
            data: queue
        });

    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
};

// @desc    Real Live Queue Status Fetch Karna
// @route   GET /api/queue/status/:doctorId
exports.getQueueStatus = async (req, res) => {
    try {
        const { doctorId } = req.params;

        // Database se us doctor ki live queue nikalna
        const queue = await Queue.findOne({ doctor: doctorId });

        if (!queue) {
            return res.status(404).json({ success: false, message: "Is doctor ki koi active queue nahi mili!" });
        }

        res.status(200).json({
            success: true,
            data: {
                doctorId: queue.doctor,
                currentToken: queue.currentToken,
                totalTokensIssued: queue.totalTokensIssued,
                activePatients: queue.activePatients
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
};