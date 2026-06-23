import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
// ignore: library_prefixes
import 'package:socket_io_client/socket_io_client.dart' as IO;

void main() {
  runApp(const SmartQueueApp());
}

class SmartQueueApp extends StatelessWidget {
  const SmartQueueApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Smart Queue Hospital System',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blueAccent),
        useMaterial3: true,
      ),
      home: const LoginPage(),
    );
  }
}

// ================= LOGIN PAGE (UPDATED WITH REAL BACKEND) =================
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  // 1. Yeh naya variable humne loading spinner dikhane ke liye add kiya hai
  bool _isLoading = false;

  // 2. Yeh hai asli function jo aapke Node.js server ko hit karega
  Future<void> _loginUser() async {
    setState(() {
      _isLoading = true;
    });

    // 🔴 AGAR IP CONFIG SE ERROR AAYE TOH US VALI COMMAND SE CHALANA JO MAINE SABSE PEHLE BATI THI
    // YAHAN APNA ASLI IPv4 ADDRESS DAALEIN (Jaise: 192.168.1.5 ya jo bhi aapka aya ho)
    final String apiUrl = 'http://localhost:5000/api/auth/login'; 
    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'email': _emailController.text.trim(),
          'phoneNumber': _emailController.text.trim(),
          'password': _passwordController.text,
        }),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        // Agar login success hua toh console mein token dikhega
        // ignore: avoid_print
        print('Token Received: ${data['token']}');
        
        if (!mounted) return;
        // Direct patient dashboard par bhej do
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const PatientDashboardPage()),
        );
      } else {
        // Agar password galat hai ya user nahi mila
        _showErrorSnackBar(data['message'] ?? 'Login Failed 🚫');
      }
    } catch (error) {
      // Agar server connect hi nahi ho paa raha hai
      _showErrorSnackBar('Server se connect nahi ho raha! Check IP/Server 📡');
      // ignore: avoid_print
      print('Login Error: $error');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.redAccent),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.local_hospital_rounded, size: 85, color: Colors.blueAccent),
                const SizedBox(height: 16),
                const Text(
                  'Smart Queue System',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.blueAccent),
                ),
                const Text(
                  'Eliminating OPD Waiting Uncertainty',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: Colors.grey, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 32),
                TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                    labelText: 'Registered Email / Mobile',
                    prefixIcon: const Icon(Icons.person_outline_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 24),
                
                // 3. YAHAN BUTTON KO UPDATE KIYA HAI:
                ElevatedButton(
                  onPressed: _isLoading ? null : _loginUser,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading 
                      ? const SizedBox(
                          height: 20, 
                          width: 20, 
                          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)
                        )
                      : const Text('Login as Patient User', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const HospitalStaffPage()),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.blueAccent,
                    side: const BorderSide(color: Colors.blueAccent, width: 1.5),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Go to Hospital Staff Desk 🏥', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ================= PATIENT DASHBOARD PAGE (WITH AI & TRAVEL UPDATES) =================
class PatientDashboardPage extends StatefulWidget {
  const PatientDashboardPage({super.key});

  @override
  State<PatientDashboardPage> createState() => _PatientDashboardPageState();
}

class _PatientDashboardPageState extends State<PatientDashboardPage> {
  int currentToken = 12;
  int waitingPatients = 8;
  late IO.Socket socket;

  @override
  void initState() {
    super.initState();
    initSocket();
  }

  void initSocket() {
    socket = IO.io('http://localhost:5000', IO.OptionBuilder()
      .setTransports(['websocket'])
      .disableAutoConnect()
      .build());
    socket.connect();

    // ignore: avoid_print
    socket.onConnect((_) => print('📱 Patient Dashboard connected to Socket!'));

    socket.on('queue_updated', (data) {
      if (mounted) {
        setState(() {
          currentToken = data['currentToken'];
          waitingPatients = data['waitingPatients'];
        });
      }
    });
  }

  @override
  void dispose() {
    socket.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('Patient Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // 🚪 AAPKA LOGOUT / EXIT OPTION WAPAS AA GAYA!
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Exit App',
            onPressed: () {
              socket.disconnect(); // Socket pipe connection saaf karo
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [Colors.blueAccent, Colors.lightBlue]),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  children: [
                    const Text('CURRENT CALLING TOKEN', style: TextStyle(color: Colors.white70, fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 1.2)),
                    const SizedBox(height: 10),
                    Text('#$currentToken', style: const TextStyle(color: Colors.white, fontSize: 56, fontWeight: FontWeight.bold, letterSpacing: 1)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      decoration: BoxDecoration(color: Colors.white.withAlpha(50), borderRadius: BorderRadius.circular(12)),
                      child: const Text('Your Token: #18', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                    child: Column(
                      children: [
                        const Icon(Icons.people_alt_rounded, color: Colors.orangeAccent, size: 28),
                        const SizedBox(height: 6),
                        const Text('Patients Waiting', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text('$waitingPatients', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.grey.shade200)),
                    child: Column(
                      children: [
                        const Icon(Icons.timer_rounded, color: Colors.greenAccent, size: 28),
                        const SizedBox(height: 6),
                        const Text('Est. Wait Time', style: TextStyle(color: Colors.grey, fontSize: 12)),
                        Text('${waitingPatients * 5} mins', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 32),
            const Text('SMART ACTIONS ⚡', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey, letterSpacing: 1.1)),
            const SizedBox(height: 12),

            // 🧭 1. SMART LEAVE HOME ALERT BUTTON CARD
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Colors.amber[100], child: Icon(Icons.directions_run_rounded, color: Colors.amber[800])),
                title: const Text('Smart Travel Tracker', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Ghar se kab nikalna hai prediction dekho'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SmartAlertPage(waitTime: waitingPatients * 5)),
                  );
                },
              ),
            ),
            const SizedBox(height: 8),

            // 🎙️ 2. VOICE ASSISTANT AI CARD
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Colors.red[100], child: const Icon(Icons.mic_rounded, color: Colors.redAccent)),
                title: const Text('Voice Assistant AI', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Bol kar automatic token book karein'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => const VoiceAssistantPage()),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= SMART ALERT & PREDICTION SCREEN =================
class SmartAlertPage extends StatelessWidget {
  final int waitTime;
  const SmartAlertPage({super.key, required this.waitTime});

  @override
  Widget build(BuildContext context) {
    int travelTime = 15;
    int bufferTime = waitTime - travelTime;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Travel Alert', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.amber[700],
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: 10),
            Icon(Icons.directions_run_rounded, size: 80, color: Colors.amber[800]),
            const SizedBox(height: 16),
            Text(
              'Uncertainty Tracker 🧭',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.amber[900]),
            ),
            const SizedBox(height: 30),
            Card(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total OPD Wait Time:', style: TextStyle(fontSize: 16)),
                        Text('~$waitTime Mins', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Your Travel Time (Live):', style: TextStyle(fontSize: 16)),
                        Text('$travelTime Mins', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blue)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: bufferTime > 5 ? Colors.green[50] : Colors.red[50],
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: bufferTime > 5 ? Colors.green : Colors.red, width: 1)
              ),
              child: Column(
                children: [
                  Text(
                    bufferTime > 5 ? 'SUGGESTION: STAY AT HOME 🏠' : 'SUGGESTION: LEAVE IMMEDIATELY 🚨',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: bufferTime > 5 ? Colors.green[800] : Colors.red[900]),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    bufferTime > 5 
                      ? 'Aap sukoon se ghar baithein. Aapko nikalne ke liye abhi bhi takriban ${bufferTime - 5} minutes bache hain.'
                      : 'Hospital mein rush chal raha hai aur aapka number aane waala hai. Abhi niklein!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, color: Colors.grey[800]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ================= VOICE ASSISTANT SCREEN =================
class VoiceAssistantPage extends StatefulWidget {
  const VoiceAssistantPage({super.key});

  @override
  State<VoiceAssistantPage> createState() => _VoiceAssistantPageState();
}

class _VoiceAssistantPageState extends State<VoiceAssistantPage> {
  bool _isListening = false;
  String _recognizedText = "Tap the microphone and tell me what you need...";
  String _aiResponse = "";

  void _simulateVoiceInput() {
    setState(() {
      _isListening = true;
      _recognizedText = "Listening...";
      _aiResponse = "";
    });

    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        _isListening = false;
        _recognizedText = '"Mujhe kal subah Civil Hospital mein aankhon ke doctor ko dikhana hai."';
        _aiResponse = 'AI Assistant: Processing Ophthalmology Dept... Your Token #24 booked successfully for tomorrow morning! 👁️✨';
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Assistant AI', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.redAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Column(
              children: [
                const SizedBox(height: 20),
                Text('Bol kar Token Book Karein 🎙️', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.redAccent[700])),
                const SizedBox(height: 8),
                const Text('Supports Hindi, Marathi, and English', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey, fontWeight: FontWeight.w500)),
              ],
            ),
            Card(
              color: Colors.grey[100],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey[300]!)),
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('YOUR SPEECH:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                    const SizedBox(height: 6),
                    Text(_recognizedText, style: TextStyle(fontSize: 16, fontStyle: FontStyle.italic, color: _isListening ? Colors.redAccent : Colors.black87)),
                    if (_aiResponse.isNotEmpty) ...[
                      const Divider(height: 32),
                      const Text('SYSTEM RESPONSE:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey)),
                      const SizedBox(height: 6),
                      Text(_aiResponse, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.green)),
                    ]
                  ],
                ),
              ),
            ),
            Column(
              children: [
                GestureDetector(
                  onTap: _simulateVoiceInput,
                  child: AvatarGlow(
                    animate: _isListening,
                    glowColor: Colors.redAccent,
                    child: CircleAvatar(
                      backgroundColor: _isListening ? Colors.red[700] : Colors.redAccent,
                      radius: 50,
                      child: Icon(_isListening ? Icons.graphic_eq_rounded : Icons.mic_rounded, color: Colors.white, size: 45),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(_isListening ? 'Listening to your voice...' : 'Tap Mic to Start Speaking', style: TextStyle(fontWeight: FontWeight.bold, color: _isListening ? Colors.red : Colors.grey[700])),
                const SizedBox(height: 40),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class AvatarGlow extends StatelessWidget {
  final Widget child;
  final bool animate;
  final Color glowColor;
  const AvatarGlow({super.key, required this.child, required this.animate, required this.glowColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: animate ? [BoxShadow(color: glowColor.withAlpha(100), blurRadius: 30, spreadRadius: 15)] : [],
      ),
      child: child,
    );
  }
}

// ================= HOSPITAL STAFF PAGE (SOCKET TRANSMITTER) =================
class HospitalStaffPage extends StatefulWidget {
  const HospitalStaffPage({super.key});

  @override
  State<HospitalStaffPage> createState() => _HospitalStaffPageState();
}

class _HospitalStaffPageState extends State<HospitalStaffPage> {
  int _currentToken = 12;
  int _waitingPatients = 8;
  late IO.Socket socket;

  @override
  void initState() {
    super.initState();
    initSocket();
  }

  void initSocket() {
    socket = IO.io('http://localhost:5000', IO.OptionBuilder()
      .setTransports(['websocket'])
      .disableAutoConnect()
      .build());
    socket.connect();
    // ignore: avoid_print
    print('🏥 Staff Desk Connected to Server!');
  }

  void _nextPatient() {
    setState(() {
      _currentToken++;
      if (_waitingPatients > 0) _waitingPatients--;
    });
    socket.emit('next_patient', {
      'currentToken': _currentToken,
      'waitingPatients': _waitingPatients,
    });
  }

  @override
  void dispose() {
    socket.disconnect();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      appBar: AppBar(
        title: const Text('Hospital Staff Desk 🏥', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueGrey[800],
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Card(
                elevation: 6,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 32),
                  child: Column(
                    children: [
                      const Text('CURRENTLY SERVING', style: TextStyle(fontSize: 14, color: Colors.grey, fontWeight: FontWeight.bold, letterSpacing: 1.1)),
                      const SizedBox(height: 12),
                      Text(
                        '#$_currentToken', 
                        style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: Colors.redAccent),
                      ),
                      const SizedBox(height: 8),
                      Text('Remaining Patients in Queue: $_waitingPatients', style: const TextStyle(fontSize: 14, color: Colors.blueGrey, fontWeight: FontWeight.w500)),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 40),
              ElevatedButton.icon(
                onPressed: _nextPatient,
                icon: const Icon(Icons.navigate_next_rounded, size: 28, color: Colors.white),
                label: const Text('Call Next Patient ➡️', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.redAccent,
                  padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}