# Vibe — Social & Messaging App

> Share moments. Chat in real time. Stay connected.

Vibe is a full-featured social app where users post photos, react in one-on-one and group chats, and build their social circle — all backed by Firebase for real-time sync and push notifications. The latest release is a complete design overhaul: a warm Solar-Gold / Champagne / Obsidian theme with live-switchable gradient palettes, a custom 3D UI toolkit, chat reactions, read receipts, and live presence.

Built for TOPS Technology as part of an internship contract (Apr 2024).

---

## Features

**Home Feed**
- Scrollable live feed of photo posts, updating in real time via Firestore streams
- Each post shows the author's avatar, username, photo, and caption
- Double-tap to like with a heart-burst animation; tap the heart or view/add comments
- Interactive 3D tilt cards that respond to touch/hover, plus a flip-card insight view
- Live like and comment counts

**Direct Messaging**
- Real-time 1-on-1 chat with text and photos
- Long-press any message to react with emoji (👍 🔥 ✨ 😂 💛)
- Read receipts (double-check) and a live header showing *Online* / *Last seen …*
- Animated three-dot typing indicator with a 3-second debounce
- Tap a photo for a zoomable, Hero-animated full-screen viewer

**Group Chat**
- Create a group with any number of friends
- Sequential message grouping — consecutive messages from the same sender collapse the avatar and name label, showing them only at the start and end of each run
- Each sender gets a consistent color label for easy identification
- Emoji reactions and image messages; inbox shows last-message preview and member count
- Group metadata stored in Firestore with a `messages` subcollection for clean security scoping

**Friends**
- Search and send friend requests
- View and manage incoming requests (with a live request-count badge on the bottom nav)
- Jump straight into a chat from the friend picker

**Posts**
- Pick a photo from your gallery and add a caption; posts go live instantly
- Edit or delete your own posts from your profile
- Comment on posts with a live comment-count badge

**Profile & Account**
- Upload and update your profile picture and name
- Toggle dark / light mode (persisted across restarts)
- Switch between four gradient palettes live — the whole app re-themes with an animated transition
- View your post history

**Presence & Notifications**
- Online status and *last seen* tracked automatically via app lifecycle
- Push notifications via Firebase Cloud Messaging, even when the app is closed

**Authentication**
- Email & password sign up / login
- Forgot password via email reset
- Session persisted across app restarts
- Auth rollback — the Firebase Auth user is deleted if the Firestore profile write fails during registration

---

## Design System

The redesign introduces a cohesive, reusable design layer shared across every screen.

**Theme & palettes** — A warm *Solar Gold* default over Champagne-light / Obsidian-dark backgrounds, with four live-switchable gradient presets:

| Palette | Feel |
|---------|------|
| Solar Gold | Tangerine orange → amber gold |
| Royal Bronze | Liquid gold → rich bronze |
| Desert Honey | Warm honey → toasted caramel |
| Obsidian Gold | Brushed titanium & champagne glow |

Palette and dark-mode choices are persisted with `shared_preferences` and applied through a Material 3 `ThemeExtension` (`VibeThemeColors`), so every color, gradient, and shadow animates smoothly on change. Any widget reads tokens via a `context.vibe` accessor.

**3D UI toolkit** (`vibe_3d.dart`) — Pure Flutter transforms + `CustomPainter`, no native plugins: an orbiting brand emblem, interactive perspective tilt cards, Y-axis flip cards, a cover-flow carousel, and a swipeable accept/decline card.

**Shared UI kit** (`vibe_ui.dart`) — Aurora glow background, frosted `GlassContainer`, gradient `VibeHeader`, `VibeAvatar` (gradient ring + online dot), consistent empty states, animated typing bubble, and a relative-time formatter.

---

## Tech Stack

| Layer | Technology |
|-------|------------|
| Framework | Flutter 3.x · Dart 3.x |
| Authentication | Firebase Auth |
| Database | Cloud Firestore |
| File Storage | Firebase Storage |
| Push Notifications | Firebase Cloud Messaging · flutter_local_notifications |
| UI | Material 3 · ThemeExtension · google_fonts (Plus Jakarta Sans + Inter) |
| Animations | flutter_animate · custom 3D transforms · Hero transitions · shimmer |
| Media | image_picker |
| Utilities | intl · shared_preferences |

---

## Project Structure

```
lib/
├── main.dart                     # App entry, theme & palette notifiers
├── firebase_options.dart         # Generated Firebase config
├── splashscreen.dart             # Animated splash with auth check
├── loginscreen.dart              # Email/password login
├── registerscreen.dart           # Sign up with avatar picker
├── forgotpassword_screen.dart    # Password reset
├── dashboardscreen.dart          # Shell: PageView + liquid-glass bottom nav
├── homescreen.dart               # Social feed (3D cards, double-tap like)
├── postscreen.dart               # Create / edit a post
├── MyPostScreen.dart             # Your own post history
├── commentsscreen.dart           # Comments on a post
├── profilescreen.dart            # Edit profile
├── accountscreen.dart            # Settings, dark mode & palette picker
├── addfriends.dart               # Discover & add people
├── myfriends.dart                # Incoming friend requests
├── MessageScreen.dart            # DM inbox + group chats entry
├── ChatScreen.dart               # 1-to-1 chat (reactions, receipts, presence)
├── FriendListScreen.dart         # Friend picker to start a DM
├── GroupListScreen.dart          # Group chat inbox
├── GroupChatScreen.dart          # Group chat with sequential grouping
├── CreateGroupScreen.dart        # Create a new group
├── services/
│   └── vibe_service.dart         # Central Firestore mutation layer (DMs, groups,
│                                 #   stories, moderation & privacy)
├── stories_screen.dart           # 24-hour Stories tray, composer & viewer*
├── forward_post_sheet.dart       # Forward a post into any chat*
├── user_profile_screen.dart      # Public profile with block/report*
└── Custom_Widget/
    ├── app_colors.dart           # Palette specs & gradients
    ├── app_theme.dart            # Material 3 themes + VibeThemeColors extension
    ├── app_routes.dart           # SlidePageRoute / FadePageRoute
    ├── vibe_3d.dart              # 3D emblem, tilt / flip / carousel / swipe cards
    ├── vibe_ui.dart              # Shared widgets (header, avatar, glass, etc.)
    ├── mycustombutton.dart       # GradientButton widget
    └── textfield.dart            # AppTextField widget
```

> \* `stories_screen.dart`, `forward_post_sheet.dart`, `user_profile_screen.dart`, and parts of `vibe_service.dart` (stories, bookmarks, block/report, privacy, group admin, message edit/unsend/reply) are implemented in the codebase but are not yet wired into the app's navigation.

---

## Getting Started

**Prerequisites**
- Flutter SDK `>=3.4.3`
- Firebase project with Auth, Firestore, Storage, and Cloud Messaging enabled

**Run locally**

```bash
git clone https://github.com/Aayush-Ramrakhyani/Messaging_App.git
cd Messaging_App
flutter pub get
flutter run
```

> Replace `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) with your own Firebase config files.

**Required Firestore indexes**

The group chat inbox query needs a composite index:

| Collection | Field 1 | Field 2 |
|------------|---------|---------|
| `groups` | `members` (Array) | `lastMessageTime` (Descending) |

Firestore will show a direct link to create it the first time `GroupListScreen` loads.

---

## License

This project was built as part of an internship at **TOPS Technology**. All rights reserved.
</content>
</invoke>
