<p align="center">
  <img src="assets/icon/reminders_logo.png" width="112" alt="Reminders logo" />
</p>

<h1 align="center">Reminders</h1>

<p align="center">
  A complete 1:1 native-quality replica of <strong>Apple's Reminders</strong> app for <strong>Android</strong> — built with pure Flutter Cupertino (<code>package:cupertino_ui</code>), zero Material Design, Riverpod, relational SQLite, and real scheduled Android local notifications.
</p>

<p align="center">
  <a href="https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Reminders-v2.0.0.apk"><strong>⬇ Download Reminders-v2.0.0.apk (Universal Android)</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/akashxeco-hash/today-daily-todo/releases/tag/v2.0.0">Release Notes →</a>
</p>

---

## Install on Android

1. Tap **[Download `Reminders-v2.0.0.apk`](https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Reminders-v2.0.0.apk)** (supports `arm64-v8a`, `armeabi-v7a`, and `x86_64`).
2. Open the APK on your Android phone (allow *Install unknown apps* if prompted).
3. Launch **Reminders** and grant notification permissions when adding your first scheduled reminder.

---

## Features

### 1. Home Screen (Lists Dashboard)
- Transparent/frosted header with **Edit** mode (toggle visibility & reorder Smart Lists; edit info, reorder, or delete custom lists).
- Pill-shaped `CupertinoSearchTextField` filtering across reminder titles, notes, URLs, and `#tags` in real time.
- **2-Column Smart Lists Grid:**
  - **Today** (`#007AFF`, live current day number inside calendar glyph)
  - **Scheduled** (`#FF3B30`)
  - **All** (`#5A5A5E`)
  - **Flagged** (`#FF9500`)
  - **Completed** (`#8E8E93`)
- **My Lists** Inset Grouped card with colored circular SF-style icons, counts, disclosures, and swipe-left Edit/Delete.
- **Dynamic Tags** wrap card appearing automatically when tags exist.
- **Frosted Bottom Toolbar:** `+ New Reminder` (left) and `Add List` (right).

### 2. List Detail Views
- Collapsible Large Title (`34pt Bold`) tinted in the list's accent color (with live formatted date on **Today**), morphing smoothly into a compact centered frosted navigation bar with `0.5dp` hairline divider and interactive left-edge swipe-back (`CupertinoPageRoute`).
- Frosted `...` pull-down popover menu: *Show List Info*, *Select Reminders* (batch Flag / Move / Complete / Delete toolbar), *Sort By* (`Manual`, `Due Date`, `Creation Date`, `Priority`, `Title`), *Show/Hide Completed*, and *Delete List*.
- Frictionless vertical inline entry (`Enter/Return` chains the next line, tapping empty space adds a row, empty drafts auto-dismiss).
- Full task row anatomy: ring-and-dot spring checkbox (**1.5s undo grace window** + repeating recurrence spawning), priority bangs (`!`, `!!`, `!!!`), Notes, URL pill, due date/time badge (System Red when overdue), repeat icon, `#tag` pills, orange Flag, expandable inline subtasks drawer, and focused blue `(i)` info button.
- Elastic 3-action swipe left: **Details** (`#8E8E93`), **Flag** (`#FF9500`), **Delete** (`#FF3B30`, full-swipe-to-delete + smooth height collapse).
- Long-press drag-and-drop vertical reordering with lift shadow and medium haptic bump.

### 3. Scheduled Timeline
- Chronological sections for **Overdue** (red), **Today**, **Tomorrow**, upcoming days of the week, and future months, with inline `+` quick-add per day section.

### 4. Reminder Details Inspector (`(i)` Modal)
- **Card 1:** Title, Notes, URL.
- **Card 2:** `Date` switch (inline graphical monthly calendar picker), `Time` switch (inline `CupertinoDatePicker` wheel), `Repeat` selector (`Never`, `Daily`, `Weekdays`, `Weekends`, `Weekly`, `Monthly`, `Yearly`).
- **Card 3:** `Tags` editor with add/remove pills and suggestions.
- **Card 4:** `Flag` switch, `Priority` picker, `List` mover, and nested `Subtasks` editor.

### 5. Add / Edit List Modal
- Glowing large circular preview icon, centered bold title input, 12 authentic Apple color swatches, and 28 crisp SF-style `CupertinoIcons`.

---

## Tech Stack

- **Flutter** (`package:cupertino_ui`, zero Material imports, `BouncingScrollPhysics`, `BackdropFilter` glass surfaces, `RoundedSuperellipseBorder` squircles)
- **Riverpod** (`flutter_riverpod` v3.5 `NotifierProvider`)
- **SQLite** (`sqflite` relational schema with foreign keys & indexes)
- **Notifications** (`flutter_local_notifications` v23 + `timezone`, background **"Mark as Completed"** action)
- **Typography** Offline-bundled static `Inter` weights (`400`–`700`) calibrated to SF Pro metrics

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
