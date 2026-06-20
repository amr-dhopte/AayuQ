const express = require('express');
const cors = require('cors');
const dotenv = require('dotenv');
const connectDB = require('./config/db');

process.env.MONGO_URI = "mongodb://127.0.0.1:27017/smart_queue_system";
const app = express();

// Database connect karne ke liye function call
connectDB();

// Middlewares
app.use(cors());
app.use(express.json());
// Auth ke routes ko initialize karna
app.use('/api/auth', require('./routes/authRoutes'));
// Queue ke routes ko initialize karna
app.use('/api/queue', require('./routes/queueRoutes'));
// Doctor ke routes ko initialize karna
app.use('/api/doctors', require('./routes/doctorRoutes'));

// Base Route
app.get('/', (req, res) => {
    res.json({ message: "Smart Queue System Backend is running live!" });
});

const PORT = process.env.PORT || 5000;

// '0.0.0.0' daalne se aapka server mobile phone se aane wali requests ke liye rasta khol dega!
app.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 Server running on port ${PORT}`);
});