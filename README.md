# Today — Daily Focus To-Do List (Android)

A minimalist, ultra-polished daily To-Do List app for Android engineered with **pure Flutter Cupertino widgets (`package:cupertino_ui`)** — **zero Material Design**, authentic iOS spring physics, frosted-glass navigation chrome, and offline SQLite persistence.

> **[⬇ Download `Today-v1.0.0.apk` (47.5 MB · Universal Android APK)](https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Today-v1.0.0.apk)**  
> Also linked in **[Releases →](https://github.com/akashxeco-hash/today-daily-todo/releases/tag/v1.0.0)**

---

## Highlights

- **100% Native iOS Aesthetic on Android** — Built strictly with `CupertinoApp`, `cupertino_ui`, and `BouncingScrollPhysics`. Zero Material imports, zero ripples, zero FABs, zero overscroll glow, and zero boxy dialogs.
- **Collapsible Large Title Header** — Bold `Today` header with a muted date eyebrow (`SATURDAY, DECEMBER 26`) that morphs smoothly into a compact centered frosted-glass bar (`BackdropFilter` blur + `0.5dp` hairline border) as you scroll.
- **Daily Fresh Slate & Midnight Rollover** — Every day automatically opens a clean vertical list keyed by local date (`yyyy-MM-dd`). Check **Yesterday** from the subtle clock icon to review unfinished/completed items and carry tasks forward in one tap.
- **Frictionless Vertical Entry** — Tap anywhere in the open space below the list (or `+ New Task`), type naturally, and press **Return / Enter** to chain straight into the next vertical task line.
- **Tactile Completion & Gestures**
  - Circular checkboxes with spring pop, progressive checkmark stroke animation, strike-through dimming, and smooth glide into the collapsible **Completed** section.
  - **Swipe left** for an elastic red **Delete** action (reveal button or full-swipe delete) with smooth height collapse and a frosted glass **Undo** pill.
  - **Long-press & drag** to reorder tasks vertically with a soft lift shadow and haptic pulse.
- **Light & True OLED Dark Mode**
  - Light: `#F2F2F7` grouped background · `#FFFFFF` squircle cards · `#007AFF` System Blue
  - Dark: `#000000` OLED black · `#1C1C1E` elevated cards · `#0A84FF` System Blue Dark
- **100% Offline & Private** — Local SQLite database (`sqflite`) and `SharedPreferences`, with bundled static `Inter` font weights calibrated to Apple SF Pro metrics. Zero network calls or accounts required.

---

## Install on Android

1. Tap **[Download `Today-v1.0.0.apk`](https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Today-v1.0.0.apk)** (universal APK — works on `arm64-v8a`, `armeabi-v7a`, and `x86_64`).
2. Open the downloaded APK on your Android phone (allow *Install unknown apps* if prompted).
3. Launch **Today** and start writing your daily list.

- **SHA-256:** `0c0f993dab26329dc547d555e84d6a2d5ad4ac8363c9fd7c6ca578896d7833a0`

---

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

### Project Structure

```text
lib/
├── main.dart                         # Pure CupertinoApp entry & edge-to-edge chrome
├── theme/                            # iOS Light/OLED Dark palette, typography & spring presets
├── models/                           # Immutable TaskItem model
├── data/                             # SQLite repository, SharedPreferences & date rollover helpers
├── state/                            # DailyTasksController (ChangeNotifier + midnight timer)
├── widgets/                          # Frosted header, checkbox, swipe row, Completed card & sheets
└── screens/                          # TodayScreen
```
