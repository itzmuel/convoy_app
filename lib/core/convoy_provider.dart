import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'models.dart';

// ─── Trip History Entry ───────────────────────────────────────────────────────
class TripRecord {
  final String convoyName;
  final int memberCount;
  final double distanceKm;
  final Duration duration;
  final DateTime date;

  const TripRecord({
    required this.convoyName,
    required this.memberCount,
    required this.distanceKm,
    required this.duration,
    required this.date,
  });
}

class ConvoyProvider extends ChangeNotifier {
  static const _uuid = Uuid();

  // ─── Current User ───────────────────────────────────────────────────────────
  final String _currentUserId = 'user_samuel';
  String _currentUserName = 'Samuel';
  String _currentCarNickname = 'BMW M340i';
  String get currentUserId => _currentUserId;
  String get currentUserName => _currentUserName;
  String get currentCarNickname => _currentCarNickname;

  void updateProfile({required String name, required String carNickname}) {
    _currentUserName = name;
    _currentCarNickname = carNickname;
    notifyListeners();
  }

  // ─── Trip History ───────────────────────────────────────────────────────────
  final List<TripRecord> _tripHistory = [];
  List<TripRecord> get tripHistory => List.unmodifiable(_tripHistory);
  int get totalConvoys => _tripHistory.length;
  double get totalDistanceKm =>
      _tripHistory.fold(0.0, (sum, t) => sum + t.distanceKm);

  // ─── Active Convoy ──────────────────────────────────────────────────────────
  Convoy? _activeConvoy;
  Convoy? get activeConvoy => _activeConvoy;
  bool get inConvoy => _activeConvoy != null;
  bool get isLeadDriver =>
      _activeConvoy?.leadDriverId == _currentUserId;

  // ─── Chat ───────────────────────────────────────────────────────────────────
  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  // ─── Demo Simulation ────────────────────────────────────────────────────────
  Timer? _simTimer;
  final Random _rng = Random();

  // Seed demo members
  static final List<ConvoyMember> _demoMembers = [
    const ConvoyMember(
      id: 'user_samuel', name: 'Samuel', carNickname: 'BMW M340i',
      avatarUrl: null, position: 1, lat: 43.6532, lng: -79.3832,
      speedKmh: 112, isConnected: true, isLead: true,
    ),
    const ConvoyMember(
      id: 'user_jay', name: 'Jay', carNickname: 'Mustang GT',
      avatarUrl: null, position: 2, lat: 43.6520, lng: -79.3845,
      speedKmh: 108, isConnected: true,
    ),
    const ConvoyMember(
      id: 'user_marcus', name: 'Marcus', carNickname: 'Audi RS5',
      avatarUrl: null, position: 3, lat: 43.6508, lng: -79.3860,
      speedKmh: 105, isConnected: true,
    ),
    const ConvoyMember(
      id: 'user_leo', name: 'Leo', carNickname: 'GTR R35',
      avatarUrl: null, position: 4, lat: 43.6495, lng: -79.3875,
      speedKmh: 99, isConnected: true,
    ),
    const ConvoyMember(
      id: 'user_aria', name: 'Aria', carNickname: 'Supra',
      avatarUrl: null, position: 5, lat: 43.6480, lng: -79.3890,
      speedKmh: 88, isConnected: true,
    ),
    const ConvoyMember(
      id: 'user_alex', name: 'Alex', carNickname: 'Civic Type R',
      avatarUrl: null, position: 6, lat: 43.6465, lng: -79.3910,
      speedKmh: 78, isConnected: false,
    ),
  ];

  static List<TrailPoint> _generateInitialTrail() {
    final trail = <TrailPoint>[];
    double lat = 43.6532;
    double lng = -79.3832;
    final now = DateTime.now();
    for (int i = 0; i < 30; i++) {
      trail.add(TrailPoint(
        lat: lat,
        lng: lng,
        timestamp: now.subtract(Duration(seconds: (30 - i) * 5)),
        type: TrailType.active,
      ));
      lat += 0.0002;
      lng += 0.0003;
    }
    return trail;
  }

  void loadDemoConvoy() {
    _activeConvoy = Convoy(
      id: 'convoy_demo',
      name: 'Toronto Night Cruise',
      inviteCode: 'TNC-2847',
      leadDriverId: 'user_samuel',
      members: List.from(_demoMembers),
      trail: _generateInitialTrail(),
      status: ConvoyStatus.active,
      destination: 'Niagara Falls, ON',
      distanceRemainingKm: 48,
      averageSpeedKmh: 112,
      startedAt: DateTime.now().subtract(const Duration(minutes: 32)),
    );
    _seedChatMessages();
    _seedTripHistory();
    _startSimulation();
    notifyListeners();
  }

  void _seedTripHistory() {
    if (_tripHistory.isNotEmpty) return;
    _tripHistory.addAll([
      TripRecord(
        convoyName: 'Sunday Niagara Run',
        memberCount: 8,
        distanceKm: 142.5,
        duration: const Duration(hours: 1, minutes: 38),
        date: DateTime.now().subtract(const Duration(days: 7)),
      ),
      TripRecord(
        convoyName: 'Wasaga Beach Cruise',
        memberCount: 5,
        distanceKm: 96.2,
        duration: const Duration(hours: 1, minutes: 12),
        date: DateTime.now().subtract(const Duration(days: 14)),
      ),
      TripRecord(
        convoyName: 'Exotic Cars Rally',
        memberCount: 12,
        distanceKm: 78.0,
        duration: const Duration(hours: 0, minutes: 55),
        date: DateTime.now().subtract(const Duration(days: 21)),
      ),
    ]);
  }

  void _seedChatMessages() {
    _messages.addAll([
      ChatMessage(
        id: _uuid.v4(), senderId: 'user_jay', senderName: 'Jay',
        text: 'Let\'s go! Following the trail 🔵',
        sentAt: DateTime.now().subtract(const Duration(minutes: 28)),
      ),
      ChatMessage(
        id: _uuid.v4(), senderId: 'user_leo', senderName: 'Leo',
        text: '🚗 Fuel Stop',
        sentAt: DateTime.now().subtract(const Duration(minutes: 15)),
        isQuickAction: true,
      ),
      ChatMessage(
        id: _uuid.v4(), senderId: 'user_marcus', senderName: 'Marcus',
        text: 'Need to stop at next exit, gas is low',
        sentAt: DateTime.now().subtract(const Duration(minutes: 14)),
      ),
      ChatMessage(
        id: _uuid.v4(), senderId: 'user_samuel', senderName: 'Samuel',
        text: 'Copy that, slowing down in 2km',
        sentAt: DateTime.now().subtract(const Duration(minutes: 13)),
      ),
    ]);
  }

  void _startSimulation() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (_activeConvoy == null) return;
      final updatedMembers = _activeConvoy!.members.map((m) {
        final newSpeed = (m.speedKmh ?? 100) + (_rng.nextDouble() * 6 - 3);
        final newLat = (m.lat ?? 43.65) + (_rng.nextDouble() * 0.0001);
        final newLng = (m.lng ?? -79.38) + (_rng.nextDouble() * 0.0001);
        return m.copyWith(
          speedKmh: newSpeed.clamp(60, 140),
          lat: newLat,
          lng: newLng,
        );
      }).toList();

      final lead = updatedMembers.firstWhere((m) => m.isLead);
      final newTrailPoint = TrailPoint(
        lat: lead.lat ?? 43.65,
        lng: lead.lng ?? -79.38,
        timestamp: DateTime.now(),
      );

      final updatedTrail = [
        ..._activeConvoy!.trail,
        newTrailPoint,
      ].takeLast(100).toList();

      final remainingKm =
          (_activeConvoy!.distanceRemainingKm ?? 48) - 0.05;
      final avgSpeed = updatedMembers
              .where((m) => m.isConnected && (m.speedKmh ?? 0) > 0)
              .map((m) => m.speedKmh ?? 0)
              .fold(0.0, (a, b) => a + b) /
          updatedMembers.where((m) => m.isConnected).length;

      _activeConvoy = Convoy(
        id: _activeConvoy!.id,
        name: _activeConvoy!.name,
        inviteCode: _activeConvoy!.inviteCode,
        leadDriverId: _activeConvoy!.leadDriverId,
        members: updatedMembers,
        trail: updatedTrail,
        status: _activeConvoy!.status,
        destination: _activeConvoy!.destination,
        distanceRemainingKm: remainingKm.clamp(0, 9999),
        averageSpeedKmh: avgSpeed,
        startedAt: _activeConvoy!.startedAt,
      );
      notifyListeners();
    });
  }

  // ─── Create Convoy ──────────────────────────────────────────────────────────
  String createConvoy({
    required String name,
    required String? destination,
    required bool isPublic,
  }) {
    final code = _generateCode();
    final me = ConvoyMember(
      id: _currentUserId,
      name: _currentUserName,
      carNickname: _currentCarNickname,
      position: 1,
      isLead: true,
      isConnected: true,
    );
    _activeConvoy = Convoy(
      id: _uuid.v4(),
      name: name,
      inviteCode: code,
      leadDriverId: _currentUserId,
      members: [me],
      status: ConvoyStatus.active,
      destination: destination,
      distanceRemainingKm: null,
      averageSpeedKmh: 0,
      startedAt: DateTime.now(),
    );
    _startSimulation();
    notifyListeners();
    return code;
  }

  bool joinConvoy(String code) {
    // In production this would verify with backend
    if (code.trim().isEmpty) return false;
    loadDemoConvoy(); // Simulate joining an existing convoy
    return true;
  }

  void leaveConvoy() {
    if (_activeConvoy != null) {
      final elapsed = _activeConvoy!.startedAt != null
          ? DateTime.now().difference(_activeConvoy!.startedAt!)
          : Duration.zero;
      final driven = (_activeConvoy!.trail.length * 0.015).clamp(0.5, 200.0);
      _tripHistory.insert(
        0,
        TripRecord(
          convoyName: _activeConvoy!.name,
          memberCount: _activeConvoy!.members.length,
          distanceKm: driven,
          duration: elapsed,
          date: DateTime.now(),
        ),
      );
    }
    _simTimer?.cancel();
    _activeConvoy = null;
    _messages.clear();
    notifyListeners();
  }

  // ─── Reorder ────────────────────────────────────────────────────────────────
  void reorderMembers(int oldIndex, int newIndex) {
    if (_activeConvoy == null) return;
    final members = List<ConvoyMember>.from(_activeConvoy!.members);
    if (newIndex > oldIndex) newIndex--;
    final member = members.removeAt(oldIndex);
    members.insert(newIndex, member);
    // Re-assign position numbers preserving lead
    final reordered = members.asMap().entries.map((e) {
      return ConvoyMember(
        id: e.value.id,
        name: e.value.name,
        carNickname: e.value.carNickname,
        avatarUrl: e.value.avatarUrl,
        position: e.key + 1,
        lat: e.value.lat,
        lng: e.value.lng,
        speedKmh: e.value.speedKmh,
        isConnected: e.value.isConnected,
        isLead: e.key == 0, // first slot is always lead
      );
    }).toList();
    _activeConvoy = Convoy(
      id: _activeConvoy!.id,
      name: _activeConvoy!.name,
      inviteCode: _activeConvoy!.inviteCode,
      leadDriverId: reordered.first.id,
      members: reordered,
      trail: _activeConvoy!.trail,
      status: _activeConvoy!.status,
      destination: _activeConvoy!.destination,
      distanceRemainingKm: _activeConvoy!.distanceRemainingKm,
      averageSpeedKmh: _activeConvoy!.averageSpeedKmh,
      startedAt: _activeConvoy!.startedAt,
    );
    notifyListeners();
  }

  // ─── Quick Actions ──────────────────────────────────────────────────────────
  void sendQuickAction(String label) {
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: _currentUserId,
      senderName: _currentUserName,
      text: label,
      sentAt: DateTime.now(),
      isQuickAction: true,
    );
    _messages.add(msg);
    notifyListeners();
  }

  void sendMessage(String text) {
    if (text.trim().isEmpty) return;
    final msg = ChatMessage(
      id: _uuid.v4(),
      senderId: _currentUserId,
      senderName: _currentUserName,
      text: text.trim(),
      sentAt: DateTime.now(),
    );
    _messages.add(msg);
    notifyListeners();
  }

  // ─── Helpers ─────────────────────────────────────────────────────────────────
  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final prefix = String.fromCharCodes(
        List.generate(3, (_) => chars.codeUnitAt(_rng.nextInt(chars.length))));
    final suffix = (_rng.nextInt(8999) + 1000).toString();
    return '$prefix-$suffix';
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }
}

extension _ListExt<T> on List<T> {
  List<T> takeLast(int n) =>
      length <= n ? this : sublist(length - n);
}
