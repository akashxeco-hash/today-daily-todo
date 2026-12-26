<p align="center">
  <img src="assets/icon/reminders_logo.png" width="112" alt="Reminders logo" />
</p>

<h1 align="center">Reminders</h1>

<p align="center">
  An iOS 26 <strong>Liquid Glass</strong> replica of <strong>Apple's Reminders</strong> for <strong>Android</strong> — pure Flutter Cupertino (<code>package:cupertino_ui</code>), zero Material Design, vibrant gradient Smart Lists, natural-language entry, Kanban Columns, Urgent full-screen alarms, Riverpod, relational SQLite, and real Android notifications.
</p>

<p align="center">
  <a href="https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Reminders-v3.0.0.apk"><strong>⬇ Download Reminders-v3.0.0.apk (Universal Android)</strong></a>
  &nbsp;·&nbsp;
  <a href="https://github.com/akashxeco-hash/today-daily-todo/releases/tag/v3.0.0">Release Notes →</a>
</p>

---

## What's New in v3.0.0 (Liquid Glass Redesign)

- **Floating Liquid Glass Chrome:** Top-right frosted capsule bar (`[Add List | ••• | Search]`), floating circular `<` back / `X` cancel / blue `✓` confirm buttons, and bottom-right accent-tinted circular **`+`** button with glowing ambient shadow.
- **2-Column Gradient Smart Lists Grid:** Luminous gradient squircle tiles matching iOS 26 — **Today** (blue, live day number), **Scheduled** (coral-red), **All** (charcoal), **Flagged** (peach-amber), **Urgent** (rose-magenta alarm clock), and **Groceries** (mint-emerald), plus toggleable **Completed**.
- **Today Time-of-Day Grouping:** Automatic **Morning**, **Afternoon**, and **Tonight** sections with signature **dotted empty circle** inline add rows, red overdue time + repeat text, Urgent alarm icon, and inline blue `#tags`.
- **Groceries & Collapsible Sections:** Green-tinted `Groceries` view with collapsible **Frozen Foods**, **Produce**, **Sauces & Condiments**, and **Seafood** sections and dotted inline entry rows.
- **Columns (Kanban Board) View:** Horizontally scrollable section columns (default on **Family Tasks**, toggleable via `•••` → *View as Columns / View as List*).
- **New Reminder Sheet with Natural-Language Date Parsing:** Typing `"Water the plants at 7am every day"` highlights the date/time/repeat phrase in blue inline, shows the **`Title: Water the plants`** preview pill, and schedules automatically alongside **Notes & URL**, **Date**, **Time**, and the **Urgent** alarm toggle.
- **Full-Screen Urgent Alarm Screen:** Pitch-black alarm view with giant bold clock time, blue **Snooze** pill, and interactive draggable **`slide to stop`** slider with glowing blue thumb rim.
- **Collapsible Folders & Shared Subtitles:** Rounded-24 elevated **My Lists** card with collapsible `Travel` group and `"This list is shared"` subtitles.
- **100% Zero Material Design:** Pure `package:cupertino_ui`, `BouncingScrollPhysics`, offline Inter font weights calibrated to SF Pro, Light & true OLED Dark modes.

---

## Install on Android

1. Tap **[Download `Reminders-v3.0.0.apk`](https://github.com/akashxeco-hash/today-daily-todo/raw/main/releases/Reminders-v3.0.0.apk)** (universal APK for `arm64-v8a`, `armeabi-v7a`, and `x86_64`).
2. Open the APK on your Android phone (allow *Install unknown apps* if prompted).
3. Launch **Reminders** and grant notification permissions when prompted for scheduled/urgent alerts.

## Development

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```
