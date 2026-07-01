import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'MakanYuk Assistant',
      theme: ThemeData(
        primarySwatch: Colors.orange,
      ),
      home: const ChatPage(),
    );
  }
}

class ChatPage extends StatefulWidget {
  const ChatPage({super.key});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController _controller = TextEditingController();
  final TextEditingController _ipController = TextEditingController();
  final List<Map<String, String>> _messages = [];
  bool _isLoading = false;

  // Alamat IP default jika pengguna belum pernah mengatur via tombol gir
  String _baseUrl = "http://10.217.238.2:8000/api/chat";

  @override
  void initState() {
    super.initState();
    _loadSavedIp(); // Otomatis memuat IP yang pernah disimpan saat aplikasi dibuka
  }

  // Fungsi untuk memuat IP dari memori HP
  void _loadSavedIp() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _baseUrl = prefs.getString('saved_ip') ?? "http://10.217.238.2:8000/api/chat";
      _ipController.text = _baseUrl;
    });
  }

  // Fungsi untuk menyimpan IP baru ke memori HP
  void _saveIp(String newUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_ip', newUrl);
    setState(() {
      _baseUrl = newUrl;
    });
    
    if (!mounted) return; // Memperbaiki peringatan async gaps
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("IP berhasil diubah ke: $_baseUrl")),
    );
  }

  // Fungsi untuk memunculkan kotak dialog Gir Pengaturan IP
  void _showSettingsDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Custom Endpoint IP"),
          content: TextField(
            controller: _ipController,
            decoration: const InputDecoration(
              hintText: "Contoh: http://192.168.1.15:8000/api/chat",
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                if (_ipController.text.trim().isNotEmpty) {
                  _saveIp(_ipController.text.trim());
                }
                Navigator.pop(context);
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );
  }

  void _sendMessage() async {
    if (_controller.text.trim().isEmpty) return;

    String userMessage = _controller.text.trim();
    _controller.clear();

    setState(() {
      _messages.add({
        "sender": "user",
        "text": userMessage,
      });
      _isLoading = true;
    });

    try {
      final response = await http.post(
        Uri.parse(_baseUrl),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode({
          "message": userMessage,
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        setState(() {
          _messages.add({
            "sender": "model",
            "text": data['reply'] ?? "Maaf, tidak ada respons yang diterima.",
          });
        });
      } else {
        setState(() {
          _messages.add({
            "sender": "model",
            "text": "Error: Gagal terhubung ke server (Status ${response.statusCode}).",
          });
        });
      }
    } catch (e) {
      setState(() {
        _messages.add({
          "sender": "model",
          "text": "Tidak dapat terhubung ke server. Pastikan server Laravel menyala dan satu Wi-Fi.",
        });
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        // 👇 SUDAH DIPERBAIKI: Duplikasi padding di bawah ini sudah dihapus
        leading: const Padding(
          padding: EdgeInsets.only(left: 8.0),
          child: CircleAvatar(
            backgroundColor: Colors.white,
            backgroundImage: AssetImage('assets/images/profil_alfath.jpeg'),
          ),
        ),
        title: const Text(
          'Alfath - Intelligent Assistant',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white),
            onPressed: _showSettingsDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              color: Colors.grey[100],
              child: ListView.builder(
                padding: const EdgeInsets.all(16.0),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final msg = _messages[index];
                  final isUser = msg["sender"] == "user";

                  return Align(
                    alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 4.0),
                      padding: const EdgeInsets.all(12.0),
                      decoration: BoxDecoration(
                        color: isUser ? Colors.orange : Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: const Radius.circular(12),
                          topRight: const Radius.circular(12),
                          bottomLeft: Radius.circular(isUser ? 12 : 0),
                          bottomRight: Radius.circular(isUser ? 0 : 12),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      child: Text(
                        msg["text"] ?? "",
                        style: TextStyle(
                          color: isUser ? Colors.white : Colors.black87,
                          fontSize: 16.0,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
                ),
              ),
            ),

          Container(
            padding: const EdgeInsets.all(8.0),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: InputDecoration(
                      hintText: 'Tanyakan info layanan...',
                      contentPadding: const EdgeInsets.symmetric(
                        vertical: 10.0,
                        horizontal: 16.0,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8.0),
                      ),
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                const SizedBox(width: 8.0),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.orange),
                  onPressed: _sendMessage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}