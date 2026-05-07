# Convoy — Real-Time Group Navigation App

A Flutter app for coordinating groups of drivers in real time. One driver leads, everyone else follows via a live GPS trail.

---

## Features built

| Feature | Status |
|---|---|
| Home Dashboard (stats, members, quick actions) | ✅ |
| Live Map with animated trail painter | ✅ |
| Create Convoy (name, destination, type, invite) | ✅ |
| Join Convoy (code or QR scan) | ✅ |
| Convoy Order view (live speeds, status) | ✅ |
| Push-to-Talk button | ✅ |
| Group Chat + Quick Action chips | ✅ |
| Profile + Settings | ✅ |
| Live simulation (members move, speeds update) | ✅ |
| Dark theme, Convoy brand colours | ✅ |

---

## Project structure

```
lib/
  main.dart                     # App entry, MaterialApp, bottom nav
  core/
    theme.dart                  # AppColors, AppTextStyles, AppTheme
    models.dart                 # Convoy, ConvoyMember, TrailPoint, ChatMessage
    convoy_provider.dart        # ChangeNotifier — all state + simulation
  widgets/
    shared_widgets.dart         # LiveBadge, MemberAvatar, StatCard, etc.
  screens/
    home/home_screen.dart       # Dashboard
    map/map_screen.dart         # Map with CustomPainter trail
    convoy/convoy_screen.dart   # Create / Join / Active convoy
    chat/chat_screen.dart       # Group chat
    profile/profile_screen.dart # Profile & settings
```

---

## Getting started

### Prerequisites

1. Install Flutter SDK: https://docs.flutter.dev/get-started/install/windows
2. Run `flutter doctor` and fix any issues

### Run the app

```bash
cd convoy_app
flutter pub get
flutter run
```

### Add fonts (optional but recommended)

Download **Urbanist** from https://fonts.google.com/specimen/Urbanist

Place the `.ttf` files in `assets/fonts/` then uncomment the `fonts:` block in `pubspec.yaml`.

---

## Next steps (production)

### Backend / Real-time

- Replace the `Timer` simulation in `convoy_provider.dart` with **Firebase Firestore** real-time listeners
- Use `geolocator` to stream actual device GPS
- Use **Socket.IO** or **Firebase Realtime Database** for <1 s location sync

### Maps

- Swap `_FakeMapCanvas` (CustomPainter) with **Google Maps Flutter** or **Mapbox**
- Draw the lead trail as a `Polyline` on the real map

### Auth

- Add Firebase Auth (Google / Apple sign-in)
- Replace `user_samuel` hard-coded ID with real UID

### Voice

- Integrate **Agora** or **LiveKit** for push-to-talk voice channels

### QR

- Wire up `mobile_scanner` in the Join screen scanner button

---

## Monetization plan

- **Free**: up to 5 cars, basic trail
- **Premium**: unlimited cars, route replay, custom themes, voice
- **Partnerships**: car clubs, rally organizers
