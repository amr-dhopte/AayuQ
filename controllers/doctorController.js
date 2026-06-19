// @desc    Saare Doctors ki list nikalna
// @route   GET /api/doctors
exports.getDoctors = async (req, res) => {
    try {
        res.status(200).json({
            success: true,
            message: "Doctors list fetched successfully!",
            data: [
                { id: "doc123", name: "Dr. Amardhopte", specialty: "Cardiologist", availability: "Available" },
                { id: "doc456", name: "Dr. Sonia", specialty: "Pediatrician", availability: "Busy" }
            ]
        });
    } catch (error) {
        res.status(500).json({ success: false, error: error.message });
    }
};