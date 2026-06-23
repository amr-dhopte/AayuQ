const User = require('../models/user');

// @desc    Naya User Register Karna (Real Database Save)
// @route   POST /api/auth/signup
exports.registerUser = async (req, res) => {
    try {
        const { name, phoneNumber, password, preferredLanguage } = req.body;

        // Check karo user pehle se toh nahi hai
        const userExists = await User.findOne({ phoneNumber });
        if (userExists) {
            return res.status(400).json({ success: false, message: "Yeh phone number pehle se registered hai!" });
        }

        // Real User create ho raha hai database mein
        const user = await User.create({
            name,
            phoneNumber,
            password, // Baad mein isme encryption (bcrypt) lagayenge
            preferredLanguage: preferredLanguage || 'hi'
        });

        res.status(201).json({
            success: true,
            message: "🎉 Real User Registered Successfully!",
            user: {
                id: user._id,
                name: user.name,
                phoneNumber: user.phoneNumber,
                preferredLanguage: user.preferredLanguage
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
};

// @desc    User Login Karna
// @route   POST /api/auth/login
exports.loginUser = async (req, res) => {
    try {
        const { phoneNumber, password } = req.body;

        const user = await User.findOne({ phoneNumber });
        console.log("👉 FRONTEND SE AAYA:", req.body);
        if (!user || user.password !== password) {
            return res.status(401).json({ success: false, message: "Invalid Number / Password!" });
        }

        res.status(200).json({
            success: true,
            message: "🔓 Login Successful!",
            user: {
                id: user._id,
                name: user.name,
                phoneNumber: user.phoneNumber
            }
        });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
};