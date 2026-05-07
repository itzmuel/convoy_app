import 'package:flutter/material.dart';

// ─── Convoy Member ────────────────────────────────────────────────────────────
class ConvoyMember {
  final String id;
  final String name;
  final String carNickname;
  final String? avatarUrl;
  final int position; // 1 = lead
  final double? lat;
  final double? lng;
  final double? speedKmh;
  final bool isConnected;
  final bool isLead;

  const ConvoyMember({
    required this.id,
    required this.name,
    required this.carNickname,
    this.avatarUrl,
    required this.position,
    this.lat,
    this.lng,
    this.speedKmh,
    this.isConnected = true,
    this.isLead = false,
  });

  ConvoyMember copyWith({
    double? lat,
    double? lng,
    double? speedKmh,
    bool? isConnected,
    int? position,
  }) {
    return ConvoyMember(
      id: id,
      name: name,
      carNickname: carNickname,
      avatarUrl: avatarUrl,
      position: position ?? this.position,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      speedKmh: speedKmh ?? this.speedKmh,
      isConnected: isConnected ?? this.isConnected,
      isLead: isLead,
    );
  }
}

// ─── Trail Point ──────────────────────────────────────────────────────────────
enum TrailType { active, danger, regroup }

class TrailPoint {
  final double lat;
  final double lng;
  final DateTime timestamp;
  final TrailType type;

  const TrailPoint({
    required this.lat,
    required this.lng,
    required this.timestamp,
    this.type = TrailType.active,
  });
}

// ─── Convoy ───────────────────────────────────────────────────────────────────
enum ConvoyStatus { idle, active, paused, ended }

class Convoy {
  final String id;
  final String name;
  final String inviteCode;
  final String leadDriverId;
  final List<ConvoyMember> members;
  final List<TrailPoint> trail;
  final ConvoyStatus status;
  final String? destination;
  final double? distanceRemainingKm;
  final double averageSpeedKmh;
  final DateTime? startedAt;

  const Convoy({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.leadDriverId,
    required this.members,
    this.trail = const [],
    this.status = ConvoyStatus.idle,
    this.destination,
    this.distanceRemainingKm,
    this.averageSpeedKmh = 0,
    this.startedAt,
  });

  bool get isLive => status == ConvoyStatus.active;
  int get activeMemberCount => members.where((m) => m.isConnected).length;
}

// ─── Quick Action ─────────────────────────────────────────────────────────────
class QuickAction {
  final String label;
  final IconData icon;
  final Color color;

  const QuickAction({
    required this.label,
    required this.icon,
    required this.color,
  });
}

// ─── Chat Message ─────────────────────────────────────────────────────────────
class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderAvatar;
  final String text;
  final DateTime sentAt;
  final bool isQuickAction;

  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderAvatar,
    required this.text,
    required this.sentAt,
    this.isQuickAction = false,
  });
}
