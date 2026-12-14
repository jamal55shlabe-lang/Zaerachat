import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import '../filters/app_filters.dart';
import 'games_screen.dart';
import 'gifts_screen.dart';
import 'chests_screen.dart';
import 'wallet_agencies_screen.dart';

class HomeScreen extends StatefulWidget {
  final String baseUrl;
  final String wsBaseUrl;

  const HomeScreen({
    super.key,
    required this.baseUrl,
    required this.wsBaseUrl,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _userController = TextEditingController(text: "user_1");
  final TextEditingController _searchController = TextEditingController();

  bool _onlyActiveRooms = false;
  bool _micActive = false;
  bool _muted = false;
  String _voiceStatus = "غير متصل بالصوت";

  WebSocketChannel? _ws;
  MediaStream? _localStream;
  final Map<String, RTCPeerConnection> _peers = {};

  final List> _rooms = [
    {"title": "ديوانية الشام العامة", "min_coins": 0, "is_active": true},
    {"title": "مجلس كبار الوكلاء", "min_coins": 500, "is_active": true},
    {"title": "سهرة الحظ والكنوز", "min_coins": 100, "is_active": true},
    {"title": "غرفة كبار الشخصيات VIP", "min_coins": 1000, "is_active": false},
  ];

  String get _currentUser {
    final clean = AppFilters.cleanText(_userController.text, bannedWords: ["admin", "root"]);
    return clean.isEmpty ? "guest" : clean;
  }

  Future<void> _toggleVoiceRoom() async {
    try {
      if (_micActive) {
        _ws?.sink.close();
        _localStream?.dispose();
        _localStream = null;
        for (final pc in _peers.values) {
          await pc.close();
        }
        _peers.clear();
        setState(() {
          _micActive = false;
          _muted = false;
          _voiceStatus = "تم إيقاف البث الصوتي";
        });
        return;
      }

      _localStream ??= await navigator.mediaDevices.getUserMedia({
        "audio": {
          "echoCancellation": true,
          "noiseSuppression": true,
          "autoGainControl": true,
        },
        "video": false,
      });

      _ws?.sink.close();
      _ws = WebSocketChannel.connect(Uri.parse("${widget.wsBaseUrl}/ws/voice/$_currentUser"));

      setState(() {
        _micActive = true;
        _voiceStatus = "المايكروفون نشط داخل الغرفة";
      });

      _ws!.stream.listen((raw) async {
        final msg = jsonDecode(raw);
        final type = msg["type"];
        final fromId = msg["from"];

        if (type == "peer-joined" && fromId != null) {
          await _createOffer(fromId);
        } else if (type == "offer" && fromId != null) {
          final pc = await _getOrCreatePeer(fromId);
          await pc.setRemoteDescription(RTCSessionDescription(msg["offer"]["sdp"], msg["offer"]["type"]));
          final answer = await pc.createAnswer();
          await pc.setLocalDescription(answer);
          _ws!.sink.add(jsonEncode({
            "type": "answer",
            "target": fromId,
            "answer": {"sdp": answer.sdp, "type": answer.type},
          }));
        } else if (type == "answer" && fromId != null) {
          await _peers[fromId]?.setRemoteDescription(
            RTCSessionDescription(msg["answer"]["sdp"], msg["answer"]["type"]),
          );
        } else if (type == "candidate" && fromId != null) {
          final c = msg["candidate"];
          await _peers[fromId]?.addCandidate(
            RTCIceCandidate(c["candidate"], c["sdpMid"], c["sdpMLineIndex"]),
          );
        } else if (type == "peer-left" && fromId != null) {
          await _peers[fromId]?.close();
          _peers.remove(fromId);
        }
      });
    } catch (e) {
      setState(() {
        _voiceStatus = "تعذر تشغيل الصوت: $e";
      });
    }
  }

  Future<RTCPeerConnection> _getOrCreatePeer(String peerId) async {
    if (_peers.containsKey(peerId)) return _peers[peerId]!;
    final pc = await createPeerConnection({
      "iceServers": [
        {"urls": "stun:stun.l.google.com:19302"}
      ]
    });
    if (_localStream != null) {
      for (final track in _localStream!.getAudioTracks()) {
        await pc.addTrack(track, _localStream!);
      }
    }
    pc.onIceCandidate = (candidate) {
      if (_ws != null) {
        _ws!.sink.add(jsonEncode({
          "type": "candidate",
          "target": peerId,
          "candidate": {
            "candidate": candidate.candidate,
            "sdpMid": candidate.sdpMid,
            "sdpMLineIndex": candidate.sdpMLineIndex,
          },
        }));
      }
    };
    _peers[peerId] = pc;
    return pc;
  }

  Future<void> _createOffer(String peerId) async {
    final pc = await _getOrCreatePeer(peerId);
    final offer = await pc.createOffer();
    await pc.setLocalDescription(offer);
    _ws?.sink.add(jsonEncode({
      "type": "offer",
      "target": peerId,
      "offer": {"sdp": offer.sdp, "type": offer.type},
    }));
  }

  void _toggleMute() {
    if (_localStream == null) return;
    setState(() {
      _muted = !_muted;
      for (final track in _localStream!.getAudioTracks()) {
        track.enabled = !_muted;
      }
    });
  }

  void _openPage(Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  @override
  void dispose() {
    _ws?.sink.close();
    _localStream?.dispose();
    for (final pc in _peers.values) {
      pc.close();
    }
    _userController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filteredRooms = AppFilters.filterRooms(
      rooms: _rooms,
      query: _searchController.text,
      onlyActive: _onlyActiveRooms,
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(title: const Text("Zaerachat - الرئيسية")),
        body: ListView(
          padding: const EdgeInsets.all(14),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("الهوية والصوت المباشر", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _userController,
                      decoration: const InputDecoration(labelText: "اسم المستخدم", border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 8),
                    Text(_voiceStatus),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: _toggleVoiceRoom,
                          child: Text(_micActive ? "إيقاف المايكروفون" : "تشغيل المايكروفون"),
                        ),
                        OutlinedButton(
                          onPressed: _toggleMute,
                          child: Text(_muted ? "إلغاء الكتم" : "كتم الصوت"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ElevatedButton(
                      onPressed: () => _openPage(GamesScreen(baseUrl: widget.baseUrl, userId: _currentUser)),
                      child: const Text("ألعاب الحظ"),
                    ),
                    ElevatedButton(
                      onPressed: () => _openPage(GiftsScreen(userId: _currentUser)),
                      child: const Text("الهدايا"),
                    ),
                    ElevatedButton(
                      onPressed: () => _openPage(ChestsScreen(baseUrl: widget.baseUrl, userId: _currentUser)),
                      child: const Text("الكنوز"),
                    ),
                    ElevatedButton(
                      onPressed: () => _openPage(WalletAgenciesScreen(baseUrl: widget.baseUrl, userId: _currentUser)),
                      child: const Text("المحفظة والوكالات والشحن"),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("فلترة الغرف الصوتية", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: "ابحث عن غرفة",
                        border: OutlineInputBorder(),
                      ),
                    ),
                    SwitchListTile(
                      title: const Text("إظهار الغرف النشطة فقط"),
                      value: _onlyActiveRooms,
                      onChanged: (val) => setState(() => _onlyActiveRooms = val),
                    ),
                    ...filteredRooms.map((r) => ListTile(
                          title: Text(r["title"]),
                          subtitle: Text("الحد الأدنى: ${r["min_coins"]} عملة"),
                          trailing: Text(r["is_active"] ? "نشطة" : "مغلقة"),
                        )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
