import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

void main() {
  runApp(EmergencyApp());
}

class EmergencyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: EmergencyScreen(),
      theme: ThemeData(
        primarySwatch: Colors.red,
      ),
    );
  }
}

class EmergencyScreen extends StatefulWidget {
  @override
  _EmergencyScreenState createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends State<EmergencyScreen> {
  static const platform = MethodChannel('com.example.emergency_app/overlay');
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  bool _isEmergency = false;
  String _safeWord = "help"; // Safe word to trigger emergency
  String _recognizedText = '';

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _startOverlay();
    _initializeSpeech();
  }

  Future<void> _requestPermissions() async {
    await [
      Permission.microphone,
      Permission.systemAlertWindow,
    ].request();
  }

  Future<void> _startOverlay() async {
    try {
      await platform.invokeMethod('startOverlay');
    } on PlatformException catch (e) {
      print("Failed to start overlay: ${e.message}");
    }
  }

  Future<void> _initializeSpeech() async {
    bool available = await _speech.initialize(
      onStatus: (status) => print('Speech status: $status'),
      onError: (error) => print('Speech error: $error'),
    );
    if (available) {
      _startListening();
    } else {
      print("Speech recognition not available");
    }
  }

  void _startListening() {
    if (!_isListening) {
      _speech.listen(
        onResult: (result) {
          setState(() {
            _recognizedText = result.recognizedWords.toLowerCase();
            if (_recognizedText.contains(_safeWord)) {
              _triggerEmergency();
            }
          });
        },
        listenFor: Duration(seconds: 30),
        pauseFor: Duration(seconds: 5),
        partialResults: true,
      );
      setState(() {
        _isListening = true;
      });
    }
  }

  Future<void> _triggerEmergency() async {
    setState(() {
      _isEmergency = true;
    });
    try {
      await platform.invokeMethod('showFullScreen');
      // Simulate calling police (replace with actual emergency call logic)
      await Future.delayed(Duration(seconds: 2));
    } on PlatformException catch (e) {
      print("Failed to show full screen: ${e.message}");
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isEmergency) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Emergency Alert!',
                style: TextStyle(fontSize: 30, color: Colors.red, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Text(
                'Police have been called.',
                style: TextStyle(fontSize: 24, color: Colors.black),
              ),
              SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  setState(() {
                    _isEmergency = false;
                  });
                  _startOverlay();
                  _startListening();
                },
                child: Text('Cancel Emergency'),
              ),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: Center(
        child: Text(
          'Listening for safe word...',
          style: TextStyle(fontSize: 20),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }
}