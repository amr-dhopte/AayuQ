const mongoose = require('mongoose');

const DoctorSchema = new mongoose.Schema({
    name: { type: String, required: true },
    department: { type: String, required: true }, // Dental, Eye, Cardiology
    hospitalName: { type: String, required: true },
    isPresent: { type: Boolean, default: false }, // Doctor live hain ya nahi
    avgTimePerPatient: { type: Number, default: 6 } // Default 6 minutes per patient
}, { timestamps: true });

module.exports = mongoose.model('Doctor', DoctorSchema);