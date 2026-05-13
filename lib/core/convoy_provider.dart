import 'dart:async';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // ─── Current User ───────────────────────────────────────────────────────────
  String get _currentUserId => _auth.currentUser?.uid ?? 'anon';
  String _currentUserName = '';
  String _currentCarNickname = '';
  String get currentUserId => _currentUserId;
  String get currentUserName => _currentUserName;
  String get currentCarNickname => _currentCarNickname;

  // ─── Trip History ───────────────────────────────────────────────────────────
  final List<TripRecord> _tripHistory = [];
  List<TripRecord> get tripHistory => List.unmodifiable(_tripHistory);
  int get totalConvoys => _tripHistory.length;
  double get totalDistanceKm =>
      _tripHistory.fold(0.0, (acc, t) => acc + t.distanceKm);

  // ─── Active Convoy ──────────────────────────────────────────────────────────
  Convoy? _activeConvoy;
  Convoy? get activeConvoy => _activeConvoy;
  bool get inConvoy => _activeConvoy != null;
  bool get isLeadDriver => _activeConvoy?.leadDriverId == _currentUserId;

  // ─── Recent Invite Code (shown by HomeScreen after creation) ────────────────
  String? _recentInviteCode;
  String? get recentInviteCode => _recentInviteCode;
  void clearRecentInviteCode() {
    _recentInviteCode = null;
    // No notifyListeners() — no widget needs to rebuild when this is cleared.
  }

  // ─── Chat ───────────────────────────────────────────────────────────────────
  final List<ChatMessage> _messages = [];
  List<ChatMessage> get messages => List.unmodifiable(_messages);

  // ─── Firestore Listeners ────────────────────────────────────────────────────
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _membersListener;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _messagesListener;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _trailListener;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _convoyListener;
  bool _hasSyncIssue = false;
  String? _syncIssueMessage;
  bool get hasSyncIssue => _hasSyncIssue;
  String? get syncIssueMessage => _syncIssueMessage;
  String get syncIssueDisplayMessage =>
      _syncIssueMessage ?? 'Connection interrupted. Reconnecting...';

  // ─── Location ───────────────────────────────────────────────────────────────
  StreamSubscription<Position>? _locationListener;
  int _trailWriteCount = 0; // throttle trail writes to every 3rd position update
  
  // ─── Settings ───────────────────────────────────────────────────────────────
  bool _notificationsEnabled = true;
  bool get notificationsEnabled => _notificationsEnabled;
  bool _locationSharingEnabled = true;
  bool get locationSharingEnabled => _locationSharingEnabled;
  bool _pttEnabled = true;
  bool get pttEnabled => _pttEnabled;
  
  // ─── Demo Mode ──────────────────────────────────────────────────────────────
  Timer? _simTimer;
  final Random _rng = Random();
  bool _demoMode = false;
  bool get demoMode => _demoMode;

  // ─── Load/Save Settings ──────────────────────────────────────────────────────
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
    _locationSharingEnabled =
        prefs.getBool('location_sharing_enabled') ?? true;
    _pttEnabled = prefs.getBool('ptt_enabled') ?? true;
  }

  Future<void> setNotificationsEnabled(bool value) async {
    _notificationsEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);
    notifyListeners();
  }

  Future<void> setLocationSharingEnabled(bool value) async {
    _locationSharingEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('location_sharing_enabled', value);

    final convoyId = _activeConvoy?.id;
    if (convoyId == null || _demoMode) {
      notifyListeners();
      return;
    }

    if (value) {
      _startLocationTracking(convoyId);
    } else {
      await _stopLocationTracking(convoyId, clearSharedLocation: true);
    }
    notifyListeners();
  }

  Future<void> setPttEnabled(bool value) async {
    _pttEnabled = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('ptt_enabled', value);
    notifyListeners();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // INIT — call after Firebase init
  // ────────────────────────────────────────────────────────────────────────────
  Future<void> init() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    String? activeConvoyId;
    try {
      final doc = await _db.collection('users').doc(uid).get();
      final data = doc.data();
      _currentUserName = (data?['name'] as String?) ?? 'Driver';
      _currentCarNickname = (data?['carNickname'] as String?) ?? 'My Car';
      activeConvoyId = data?['activeConvoyId'] as String?;
    } catch (_) {
      _currentUserName = 'Driver';
      _currentCarNickname = 'My Car';
    }
    try {
      await _loadTripHistory();
    } catch (_) {
      // Ignore — index may not exist yet on first run
    }
    try {
      await _loadSettings();
    } catch (_) {
      // Ignore — settings may not exist yet on first run
    }
    if (activeConvoyId != null && activeConvoyId.isNotEmpty) {
      await _restoreActiveConvoy(activeConvoyId);
    }
    notifyListeners();
  }

  Future<void> _restoreActiveConvoy(String convoyId) async {
    try {
      final convoyDoc = await _db.collection('convoys').doc(convoyId).get();
      if (!convoyDoc.exists) {
        await _setActiveConvoyForCurrentUser(null);
        return;
      }

      final data = convoyDoc.data()!;
      final status = _parseStatus(data['status'] as String? ?? 'active');
      if (status != ConvoyStatus.active) {
        await _setActiveConvoyForCurrentUser(null);
        return;
      }

      final membersSnap = await _db
          .collection('convoys')
          .doc(convoyId)
          .collection('members')
          .get();

      final members = membersSnap.docs
          .map((doc) => _memberFromDoc(doc.data()))
          .toList();
      members.sort((a, b) => a.position.compareTo(b.position));

      final isCurrentUserMember =
          members.any((member) => member.id == _currentUserId);
      if (!isCurrentUserMember) {
        await _setActiveConvoyForCurrentUser(null);
        return;
      }

      _activeConvoy = Convoy(
        id: convoyId,
        name: (data['name'] as String?) ?? 'Convoy',
        inviteCode: (data['inviteCode'] as String?) ?? '',
        leadDriverId: (data['leadDriverId'] as String?) ?? '',
        members: members,
        status: status,
        destination: data['destination'] as String?,
        distanceRemainingKm: (data['distanceRemainingKm'] as num?)?.toDouble(),
        averageSpeedKmh: ((data['averageSpeedKmh'] as num?) ?? 0).toDouble(),
        startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      );

      _startFirestoreListeners(convoyId);
      _startLocationTracking(convoyId);
    } catch (_) {
      await _setActiveConvoyForCurrentUser(null);
    }
  }

  Future<void> _setActiveConvoyForCurrentUser(String? convoyId) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _db.collection('users').doc(uid).set({
      'activeConvoyId': convoyId,
    }, SetOptions(merge: true)).catchError((_) {});
  }

  Future<void> _loadTripHistory() async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final snap = await _db
        .collection('users')
        .doc(uid)
        .collection('trips')
        .orderBy('date', descending: true)
        .limit(20)
        .get();
    _tripHistory.clear();
    for (final doc in snap.docs) {
      final d = doc.data();
      _tripHistory.add(TripRecord(
        convoyName: (d['convoyName'] as String?) ?? '',
        memberCount: (d['memberCount'] as int?) ?? 0,
        distanceKm: ((d['distanceKm'] as num?) ?? 0).toDouble(),
        duration: Duration(seconds: (d['durationSeconds'] as int?) ?? 0),
        date: (d['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      ));
    }
  }

  void updateProfile({required String name, required String carNickname}) {
    _currentUserName = name;
    _currentCarNickname = carNickname;
    _db.collection('users').doc(_currentUserId).update({
      'name': name,
      'carNickname': carNickname,
    }).catchError((_) {});
    notifyListeners();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // CREATE CONVOY
  // ────────────────────────────────────────────────────────────────────────────
  Future<String> createConvoy({
    required String name,
    required String? destination,
    required bool isPublic,
  }) async {
    final code = _generateCode();
    final convoyId = _uuid.v4();
    final now = DateTime.now();

    await _db.collection('convoys').doc(convoyId).set({
      'name': name.trim(),
      'inviteCode': code,
      'leadDriverId': _currentUserId,
      'status': 'active',
      'destination': destination?.trim() ?? '',
      'isPublic': isPublic,
      'distanceRemainingKm': null,
      'averageSpeedKmh': 0.0,
      'startedAt': Timestamp.fromDate(now),
    });

    await _db
        .collection('convoys')
        .doc(convoyId)
        .collection('members')
        .doc(_currentUserId)
        .set({
      'id': _currentUserId,
      'name': _currentUserName,
      'carNickname': _currentCarNickname,
      'avatarUrl': null,
      'position': 1,
      'lat': null,
      'lng': null,
      'speedKmh': 0.0,
      'isConnected': true,
      'isLead': true,
      'lastUpdated': FieldValue.serverTimestamp(),
    });

    _activeConvoy = Convoy(
      id: convoyId,
      name: name.trim(),
      inviteCode: code,
      leadDriverId: _currentUserId,
      members: [
        ConvoyMember(
          id: _currentUserId,
          name: _currentUserName,
          carNickname: _currentCarNickname,
          position: 1,
          isLead: true,
          isConnected: true,
        ),
      ],
      status: ConvoyStatus.active,
      destination: destination,
      averageSpeedKmh: 0,
      startedAt: now,
    );

    _recentInviteCode = code;
    await _setActiveConvoyForCurrentUser(convoyId);
    _startFirestoreListeners(convoyId);
    _startLocationTracking(convoyId);
    notifyListeners();
    return code;
  }

  // ────────────────────────────────────────────────────────────────────────────
  // JOIN CONVOY
  // ────────────────────────────────────────────────────────────────────────────
  Future<bool> joinConvoy(String code) async {
    final trimmed = code.trim().toUpperCase();
    if (trimmed.isEmpty) return false;

    try {
      final snap = await _db
          .collection('convoys')
          .where('inviteCode', isEqualTo: trimmed)
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (snap.docs.isEmpty) return false;

      final doc = snap.docs.first;
      final data = doc.data();
      final convoyId = doc.id;

      final membersSnap = await _db
          .collection('convoys')
          .doc(convoyId)
          .collection('members')
          .get();
      final nextPosition = membersSnap.docs.length + 1;

      await _db
          .collection('convoys')
          .doc(convoyId)
          .collection('members')
          .doc(_currentUserId)
          .set({
        'id': _currentUserId,
        'name': _currentUserName,
        'carNickname': _currentCarNickname,
        'avatarUrl': null,
        'position': nextPosition,
        'lat': null,
        'lng': null,
        'speedKmh': 0.0,
        'isConnected': true,
        'isLead': false,
        'lastUpdated': FieldValue.serverTimestamp(),
      });

      final members = membersSnap.docs
          .map((m) => _memberFromDoc(m.data()))
          .toList();
      members.add(ConvoyMember(
        id: _currentUserId,
        name: _currentUserName,
        carNickname: _currentCarNickname,
        position: nextPosition,
        isConnected: true,
      ));

      _activeConvoy = Convoy(
        id: convoyId,
        name: (data['name'] as String?) ?? 'Convoy',
        inviteCode: trimmed,
        leadDriverId: (data['leadDriverId'] as String?) ?? '',
        members: members,
        status: ConvoyStatus.active,
        destination: data['destination'] as String?,
        averageSpeedKmh:
            ((data['averageSpeedKmh'] as num?) ?? 0).toDouble(),
        startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      );

      await _setActiveConvoyForCurrentUser(convoyId);
      _startFirestoreListeners(convoyId);
      _startLocationTracking(convoyId);
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }

  // ────────────────────────────────────────────────────────────────────────────
  // LEAVE CONVOY
  // ────────────────────────────────────────────────────────────────────────────
  Future<void> leaveConvoy() async {
    if (_activeConvoy == null) return;
    final convoy = _activeConvoy!;

    final elapsed = convoy.startedAt != null
        ? DateTime.now().difference(convoy.startedAt!)
        : Duration.zero;
    final driven = (convoy.trail.length * 0.015).clamp(0.5, 200.0);
    final record = TripRecord(
      convoyName: convoy.name,
      memberCount: convoy.members.length,
      distanceKm: driven,
      duration: elapsed,
      date: DateTime.now(),
    );
    _tripHistory.insert(0, record);
    if (!_demoMode) _saveTripRecord(record);

    if (!_demoMode) {
      await _db
          .collection('convoys')
          .doc(convoy.id)
          .collection('members')
          .doc(_currentUserId)
          .delete()
          .catchError((_) {});
      await _setActiveConvoyForCurrentUser(null);
    }

    _cancelListeners();
    _simTimer?.cancel();
    _activeConvoy = null;
    _messages.clear();
    _demoMode = false;
    _trailWriteCount = 0;
    _clearSyncIssue();
    notifyListeners();
  }

  Future<void> endTrip() async {
    if (_activeConvoy == null || !isLeadDriver) return;
    final convoy = _activeConvoy!;

    final elapsed = convoy.startedAt != null
        ? DateTime.now().difference(convoy.startedAt!)
        : Duration.zero;
    final driven = (convoy.trail.length * 0.015).clamp(0.5, 200.0);
    final record = TripRecord(
      convoyName: convoy.name,
      memberCount: convoy.members.length,
      distanceKm: driven,
      duration: elapsed,
      date: DateTime.now(),
    );
    _tripHistory.insert(0, record);
    if (!_demoMode) {
      _saveTripRecord(record);
      await _db.collection('convoys').doc(convoy.id).update({
        'status': 'ended',
      }).catchError((_) {});
      await _setActiveConvoyForCurrentUser(null);
    }

    _cancelListeners();
    _simTimer?.cancel();
    _activeConvoy = null;
    _messages.clear();
    _demoMode = false;
    _trailWriteCount = 0;
    _clearSyncIssue();
    notifyListeners();
  }

  void _saveTripRecord(TripRecord r) {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    _db.collection('users').doc(uid).collection('trips').add({
      'convoyName': r.convoyName,
      'memberCount': r.memberCount,
      'distanceKm': r.distanceKm,
      'durationSeconds': r.duration.inSeconds,
      'date': Timestamp.fromDate(r.date),
    }).then((_) {}, onError: (_) {});
  }

  // ────────────────────────────────────────────────────────────────────────────
  // FIRESTORE LISTENERS
  // ────────────────────────────────────────────────────────────────────────────
  void _startFirestoreListeners(String convoyId) {
    _cancelListeners();
    _clearSyncIssue();

    _convoyListener = _db
        .collection('convoys')
        .doc(convoyId)
        .snapshots()
        .listen((snap) {
      _clearSyncIssue();
      if (!snap.exists || _activeConvoy == null) return;
      final d = snap.data()!;
      final status = _parseStatus(d['status'] as String? ?? 'active');
      if (status == ConvoyStatus.ended) {
        unawaited(_setActiveConvoyForCurrentUser(null));
        _cancelListeners();
        _simTimer?.cancel();
        _activeConvoy = null;
        _messages.clear();
        notifyListeners();
        return;
      }
      _activeConvoy = Convoy(
        id: _activeConvoy!.id,
        name: (d['name'] as String?) ?? _activeConvoy!.name,
        inviteCode: _activeConvoy!.inviteCode,
        leadDriverId:
            (d['leadDriverId'] as String?) ?? _activeConvoy!.leadDriverId,
        members: _activeConvoy!.members,
        trail: _activeConvoy!.trail,
        status: status,
        destination: (d['destination'] as String?)?.isNotEmpty == true
            ? d['destination'] as String
            : _activeConvoy!.destination,
        distanceRemainingKm:
            ((d['distanceRemainingKm'] as num?) ??
                    _activeConvoy!.distanceRemainingKm)
                ?.toDouble(),
        averageSpeedKmh:
            ((d['averageSpeedKmh'] as num?) ?? _activeConvoy!.averageSpeedKmh)
                .toDouble(),
        startedAt: _activeConvoy!.startedAt,
      );
      notifyListeners();
    }, onError: (Object _) {
      _setSyncIssue('Convoy connection interrupted. Reconnecting...');
    });

    _membersListener = _db
        .collection('convoys')
        .doc(convoyId)
        .collection('members')
        .snapshots()
        .listen((snap) {
      _clearSyncIssue();
      if (_activeConvoy == null) return;
      final members =
          snap.docs.map((d) => _memberFromDoc(d.data())).toList();
      members.sort((a, b) => a.position.compareTo(b.position));
      final connected = members.where((m) => m.isConnected).toList();
      final avgSpeed = connected.isEmpty
          ? 0.0
          : connected
                  .where((m) => (m.speedKmh ?? 0) > 0)
                  .map((m) => m.speedKmh ?? 0)
                  .fold(0.0, (a, b) => a + b) /
              connected.length;
      _activeConvoy = Convoy(
        id: _activeConvoy!.id,
        name: _activeConvoy!.name,
        inviteCode: _activeConvoy!.inviteCode,
        leadDriverId: _activeConvoy!.leadDriverId,
        members: members,
        trail: _activeConvoy!.trail,
        status: _activeConvoy!.status,
        destination: _activeConvoy!.destination,
        distanceRemainingKm: _activeConvoy!.distanceRemainingKm,
        averageSpeedKmh: avgSpeed,
        startedAt: _activeConvoy!.startedAt,
      );
      notifyListeners();
    }, onError: (Object _) {
      _setSyncIssue('Member updates are delayed. Reconnecting...');
    });

    _messagesListener = _db
        .collection('convoys')
        .doc(convoyId)
        .collection('messages')
        .orderBy('sentAt', descending: false)
        .limitToLast(100)
        .snapshots()
        .listen((snap) {
      _clearSyncIssue();
      _messages.clear();
      for (final doc in snap.docs) {
        final d = doc.data();
        _messages.add(ChatMessage(
          id: doc.id,
          senderId: (d['senderId'] as String?) ?? '',
          senderName: (d['senderName'] as String?) ?? '',
          text: (d['text'] as String?) ?? '',
          sentAt: (d['sentAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          isQuickAction: (d['isQuickAction'] as bool?) ?? false,
        ));
      }
      notifyListeners();
    }, onError: (Object _) {
      _setSyncIssue('Chat sync is delayed. Reconnecting...');
    });

    _trailListener = _db
        .collection('convoys')
        .doc(convoyId)
        .collection('trail')
        .orderBy('timestamp', descending: false)
        .limitToLast(100)
        .snapshots()
        .listen((snap) {
      _clearSyncIssue();
      if (_activeConvoy == null) return;
      final trail = snap.docs.map((d) {
        final data = d.data();
        return TrailPoint(
          lat: ((data['lat'] as num?) ?? 0).toDouble(),
          lng: ((data['lng'] as num?) ?? 0).toDouble(),
          timestamp:
              (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
          type: _parseTrailType(data['type'] as String? ?? 'active'),
        );
      }).toList();
      _activeConvoy = Convoy(
        id: _activeConvoy!.id,
        name: _activeConvoy!.name,
        inviteCode: _activeConvoy!.inviteCode,
        leadDriverId: _activeConvoy!.leadDriverId,
        members: _activeConvoy!.members,
        trail: trail,
        status: _activeConvoy!.status,
        destination: _activeConvoy!.destination,
        distanceRemainingKm: _activeConvoy!.distanceRemainingKm,
        averageSpeedKmh: _activeConvoy!.averageSpeedKmh,
        startedAt: _activeConvoy!.startedAt,
      );
      notifyListeners();
    }, onError: (Object _) {
      _setSyncIssue('Map trail sync is delayed. Reconnecting...');
    });
  }

  void _setSyncIssue(String message) {
    final changed = !_hasSyncIssue || _syncIssueMessage != message;
    _hasSyncIssue = true;
    _syncIssueMessage = message;
    if (changed) notifyListeners();
  }

  void _clearSyncIssue() {
    if (!_hasSyncIssue && _syncIssueMessage == null) return;
    _hasSyncIssue = false;
    _syncIssueMessage = null;
    notifyListeners();
  }

  void retrySync() {
    if (_activeConvoy == null || _demoMode) return;
    final convoyId = _activeConvoy!.id;
    _cancelListeners();
    _setSyncIssue('Reconnecting convoy sync...');
    _startFirestoreListeners(convoyId);
    _startLocationTracking(convoyId);
  }

  void _cancelListeners() {
    _membersListener?.cancel();
    _messagesListener?.cancel();
    _trailListener?.cancel();
    _convoyListener?.cancel();
    _locationListener?.cancel();
    _membersListener = null;
    _messagesListener = null;
    _trailListener = null;
    _convoyListener = null;
    _locationListener = null;
  }

  // ────────────────────────────────────────────────────────────────────────────
  // LOCATION TRACKING
  // ────────────────────────────────────────────────────────────────────────────
  Future<void> _stopLocationTracking(
    String convoyId, {
    bool clearSharedLocation = false,
  }) async {
    await _locationListener?.cancel();
    _locationListener = null;

    if (!clearSharedLocation) return;

    _trailWriteCount = 0;
    await _db
        .collection('convoys')
        .doc(convoyId)
        .collection('members')
        .doc(_currentUserId)
        .update({
      'lat': null,
      'lng': null,
      'speedKmh': 0.0,
      'lastUpdated': FieldValue.serverTimestamp(),
    }).catchError((_) {});
  }

  Future<void> _startLocationTracking(String convoyId) async {
    await _locationListener?.cancel();
    _locationListener = null;
    if (!_locationSharingEnabled) return;

    LocationPermission perm = await Geolocator.checkPermission();
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.deniedForever ||
        perm == LocationPermission.denied) { return; }

    const settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 20, // fire every 20m — reduces writes and rebuilds
    );

    _locationListener =
        Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) {
        if (_activeConvoy == null) return;
        _db
            .collection('convoys')
            .doc(convoyId)
            .collection('members')
            .doc(_currentUserId)
            .update({
          'lat': pos.latitude,
          'lng': pos.longitude,
          'speedKmh': (pos.speed * 3.6).clamp(0, 300),
          'isConnected': true,
          'lastUpdated': FieldValue.serverTimestamp(),
          }).then((_) {}, onError: (_) {});

        if (isLeadDriver) {
          _trailWriteCount++;
          if (_trailWriteCount % 3 == 0) {
            // Write trail every ~60m to reduce Firestore churn.
            _db
                .collection('convoys')
                .doc(convoyId)
                .collection('trail')
                .add({
              'lat': pos.latitude,
              'lng': pos.longitude,
              'timestamp': FieldValue.serverTimestamp(),
              'type': 'active',
            }).then((_) {}, onError: (_) {});
          }
        }
      },
    );
  }

  // ────────────────────────────────────────────────────────────────────────────
  // CHAT
  // ────────────────────────────────────────────────────────────────────────────
  void sendMessage(String text) {
    if (text.trim().isEmpty || _activeConvoy == null) return;
    if (_demoMode) {
      _messages.add(ChatMessage(
        id: _uuid.v4(),
        senderId: _currentUserId,
        senderName: _currentUserName,
        text: text.trim(),
        sentAt: DateTime.now(),
      ));
      notifyListeners();
      return;
    }
    _db
        .collection('convoys')
        .doc(_activeConvoy!.id)
        .collection('messages')
        .add({
      'senderId': _currentUserId,
      'senderName': _currentUserName,
      'text': text.trim(),
      'sentAt': FieldValue.serverTimestamp(),
      'isQuickAction': false,
    }).then((_) {}, onError: (_) {});
  }

  void sendQuickAction(String label) {
    if (_activeConvoy == null) return;
    if (_demoMode) {
      _messages.add(ChatMessage(
        id: _uuid.v4(),
        senderId: _currentUserId,
        senderName: _currentUserName,
        text: label,
        sentAt: DateTime.now(),
        isQuickAction: true,
      ));
      notifyListeners();
      return;
    }
    _db
        .collection('convoys')
        .doc(_activeConvoy!.id)
        .collection('messages')
        .add({
      'senderId': _currentUserId,
      'senderName': _currentUserName,
      'text': label,
      'sentAt': FieldValue.serverTimestamp(),
      'isQuickAction': true,
    }).then((_) {}, onError: (_) {});
  }

  // ────────────────────────────────────────────────────────────────────────────
  // REORDER MEMBERS
  // ────────────────────────────────────────────────────────────────────────────
  void reorderMembers(int oldIndex, int newIndex) {
    if (_activeConvoy == null) return;
    final members = List<ConvoyMember>.from(_activeConvoy!.members);
    if (newIndex > oldIndex) newIndex--;
    final member = members.removeAt(oldIndex);
    members.insert(newIndex, member);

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
        isLead: e.key == 0,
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

    if (!_demoMode) {
      final batch = _db.batch();
      for (final m in reordered) {
        final ref = _db
            .collection('convoys')
            .doc(_activeConvoy!.id)
            .collection('members')
            .doc(m.id);
        batch.update(ref, {'position': m.position, 'isLead': m.isLead});
      }
      batch.update(
        _db.collection('convoys').doc(_activeConvoy!.id),
        {'leadDriverId': reordered.first.id},
      );
      batch.commit().catchError((_) {});
    }

    notifyListeners();
  }

  // ────────────────────────────────────────────────────────────────────────────
  // DEMO MODE
  // ────────────────────────────────────────────────────────────────────────────
  void loadDemoConvoy() {
    _demoMode = true;
    if (_currentUserName.isEmpty) { _currentUserName = 'Samuel'; }
    if (_currentCarNickname.isEmpty) { _currentCarNickname = 'BMW M340i'; }

    final demoMembers = [
      ConvoyMember(
        id: _currentUserId,
        name: _currentUserName,
        carNickname: _currentCarNickname,
        position: 1,
        lat: 43.6532,
        lng: -79.3832,
        speedKmh: 112,
        isConnected: true,
        isLead: true,
      ),
      const ConvoyMember(
        id: 'user_jay', name: 'Jay', carNickname: 'Mustang GT',
        position: 2, lat: 43.6520, lng: -79.3845,
        speedKmh: 108, isConnected: true,
      ),
      const ConvoyMember(
        id: 'user_marcus', name: 'Marcus', carNickname: 'Audi RS5',
        position: 3, lat: 43.6508, lng: -79.3860,
        speedKmh: 105, isConnected: true,
      ),
      const ConvoyMember(
        id: 'user_leo', name: 'Leo', carNickname: 'GTR R35',
        position: 4, lat: 43.6495, lng: -79.3875,
        speedKmh: 99, isConnected: true,
      ),
      const ConvoyMember(
        id: 'user_aria', name: 'Aria', carNickname: 'Supra',
        position: 5, lat: 43.6480, lng: -79.3890,
        speedKmh: 88, isConnected: true,
      ),
      const ConvoyMember(
        id: 'user_alex', name: 'Alex', carNickname: 'Civic Type R',
        position: 6, lat: 43.6465, lng: -79.3910,
        speedKmh: 78, isConnected: false,
      ),
    ];

    _activeConvoy = Convoy(
      id: 'convoy_demo',
      name: 'Toronto Night Cruise',
      inviteCode: 'TNC-2847',
      leadDriverId: _currentUserId,
      members: demoMembers,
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
      ));
      lat += 0.0002;
      lng += 0.0003;
    }
    return trail;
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
        id: _uuid.v4(), senderId: _currentUserId, senderName: _currentUserName,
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
      final updatedTrail =
          [..._activeConvoy!.trail, newTrailPoint].takeLast(100).toList();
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

  // ────────────────────────────────────────────────────────────────────────────
  // HELPERS
  // ────────────────────────────────────────────────────────────────────────────
  ConvoyMember _memberFromDoc(Map<String, dynamic> d) {
    return ConvoyMember(
      id: (d['id'] as String?) ?? '',
      name: (d['name'] as String?) ?? 'Unknown',
      carNickname: (d['carNickname'] as String?) ?? '',
      avatarUrl: d['avatarUrl'] as String?,
      position: (d['position'] as int?) ?? 99,
      lat: (d['lat'] as num?)?.toDouble(),
      lng: (d['lng'] as num?)?.toDouble(),
      speedKmh: (d['speedKmh'] as num?)?.toDouble(),
      isConnected: (d['isConnected'] as bool?) ?? true,
      isLead: (d['isLead'] as bool?) ?? false,
    );
  }

  ConvoyStatus _parseStatus(String s) {
    switch (s) {
      case 'active': return ConvoyStatus.active;
      case 'paused': return ConvoyStatus.paused;
      case 'ended': return ConvoyStatus.ended;
      default: return ConvoyStatus.idle;
    }
  }

  TrailType _parseTrailType(String s) {
    switch (s) {
      case 'danger': return TrailType.danger;
      case 'regroup': return TrailType.regroup;
      default: return TrailType.active;
    }
  }

  String _generateCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final prefix = String.fromCharCodes(
        List.generate(3, (_) => chars.codeUnitAt(_rng.nextInt(chars.length))));
    final suffix = (_rng.nextInt(8999) + 1000).toString();
    return '$prefix-$suffix';
  }

  @override
  void dispose() {
    _cancelListeners();
    _simTimer?.cancel();
    super.dispose();
  }
}

extension _ListExt<T> on List<T> {
  List<T> takeLast(int n) =>
      length <= n ? this : sublist(length - n);
}
