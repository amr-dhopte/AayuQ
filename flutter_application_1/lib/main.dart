import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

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

// ================= PATIENT DASHBOARD =================
class PatientDashboardPage extends StatefulWidget {
  const PatientDashboardPage({super.key});

  @override
  State<PatientDashboardPage> createState() => _PatientDashboardPageState();
}

class _PatientDashboardPageState extends State<PatientDashboardPage> {
  int currentCallingToken = 12;
  int myTokenNumber = 18;
  int estimatedWaitTime = 24;

  void _refreshQueueStatus() {
    setState(() {
      if (currentCallingToken < myTokenNumber) {
        currentCallingToken++;
        estimatedWaitTime = (myTokenNumber - currentCallingToken) * 4;
      } else {
        estimatedWaitTime = 0;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Dashboard', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueAccent,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Welcome, Sonia! 👋', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),

            // Token Card
            Card(
              elevation: 4,
              shadowColor: Colors.blueAccent.withValues(alpha: 0.2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Active Token:', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: Colors.green[100], borderRadius: BorderRadius.circular(20)),
                          child: Text('#$currentCallingToken Calling', style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Your Token Number:', style: TextStyle(fontSize: 16)),
                        Text('#$myTokenNumber', style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.blueAccent)),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Status:', style: TextStyle(fontSize: 16)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            estimatedWaitTime > 0 ? '~$estimatedWaitTime Mins Wait' : 'Your Turn! Go Inside 🏃‍♂️',
                            textAlign: TextAlign.end,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: estimatedWaitTime > 0 ? Colors.orangeAccent : Colors.green),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _refreshQueueStatus,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Refresh Live Status'),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(45)),
            ),
            const SizedBox(height: 20),

            // NEW: QUEUE PREDICTION & SMART ALERT CARD
            Card(
              elevation: 3,
              color: Colors.amber[50],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.amber[300]!)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  backgroundColor: Colors.amber,
                  child: Icon(Icons.add_location_alt_rounded, color: Colors.black87),
                ),
                title: const Text('Ghar se Kab Niklein? 🚗', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87)),
                subtitle: const Text('Smart prediction based on distance & queue speed.'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.black54),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => SmartAlertPage(waitTime: estimatedWaitTime)),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),

            // Voice Assistant Card
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: const CircleAvatar(
                  backgroundColor: Colors.blueAccent,
                  child: Icon(Icons.mic, color: Colors.white),
                ),
                title: const Text('Voice-First OPD Booking', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('Tap to book token using regional voice commands'),
                trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16, color: Colors.grey),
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

// ================= NEW: SMART ALERT & PREDICTION SCREEN =================
class SmartAlertPage extends StatelessWidget {
  final int waitTime;
  const SmartAlertPage({super.key, required this.waitTime});

  @override
  Widget build(BuildContext context) {
    // Basic logic: Maan lo hospital pahunchne me 15 mins lagte hain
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

            // Summary Info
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

            // Final Decision Box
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
                      ? 'Aap sukoon se ghar baithein. Aapko nikalne ke liye abhi bhi taxriban ${bufferTime - 5} minutes bache hain.'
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
        boxShadow: animate ? [BoxShadow(color: glowColor.withValues(alpha: 0.4), blurRadius: 30, spreadRadius: 15)] : [],
      ),
      child: child,
    );
  }
}

// ================= HOSPITAL STAFF DASHBOARD =================
class HospitalStaffPage extends StatefulWidget {
  const HospitalStaffPage({super.key});

  @override
  State<HospitalStaffPage> createState() => _HospitalStaffPageState();
}

class _HospitalStaffPageState extends State<HospitalStaffPage> {
  int liveTokenCounter = 12;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hospital OPD Counter', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.indigo,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.assignment_ind_rounded, size: 100, color: Colors.indigo),
            const SizedBox(height: 16),
            const Text('OPD Counter Desk 1', textAlign: TextAlign.center, style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const Text('Civil Hospital - General Medicine', textAlign: TextAlign.center, style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 40),
            Card(
              color: Colors.indigo[50],
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 32.0),
                child: Column(
                  children: [
                    const Text('CURRENTLY CALLING TOKEN', style: TextStyle(fontSize: 14, color: Colors.indigo, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Text('#$liveTokenCounter', style: const TextStyle(fontSize: 64, fontWeight: FontWeight.bold, color: Colors.indigo)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  liveTokenCounter++;
                });
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 20),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.navigate_next_rounded, size: 32),
                  SizedBox(width: 8),
                  Text('NEXT PATIENT', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}