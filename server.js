const express = require('express');
const cors = require('cors');
const http = require('http'); // 1. Built-in HTTP module import kiya
const { Server } = require('socket.io'); // 2. Socket.io se Server nikala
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

// 3. Express app ko HTTP server mein wrap kiya
const server = http.createServer(app);

// 4. Socket.io ko is HTTP server par initialize kiya
const io = new Server(server, {
    cors: {
        origin: "*", // Kisi bhi device (jaise aapke phone) ko connect hone dega
        methods: ["GET", "POST"]
    }
});

// 5. Jab koi client (mobile phone) connect hoga
io.on('connection', (socket) => {
    console.log(`🔌 A user connected via Socket: ${socket.id}`);

    // Jab Nurse 'Next' dabayegi, toh woh server ko batayegi
    socket.on('next_patient', (data) => {
        console.log(" Nurse clicked Next! New queue status:", data);
        // Yeh line saare connected phones ko naya number bhej degi instant!
        io.emit('queue_updated', data);
    });

    socket.on('disconnect', () => {
        console.log('❌ User disconnected from socket');
    });
});

// '0.0.0.0' daalne se aapka server mobile phone se aane wali requests ke liye rasta khol dega!
server.listen(PORT, '0.0.0.0', () => {
    console.log(`🚀 Server running on port ${PORT}`);
});