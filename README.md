# Vibe — Social & Messaging App

> Share moments. Chat in real time. Stay connected.

Vibe is a full-featured social app where users post photos, share 24-hour stories, react in one-on-one and group chats, and build their social circle — all backed by Firebase for real-time sync and push notifications. The app ships with a warm Solar-Gold / Champagne / Obsidian design, live-switchable gradient palettes, a custom 3D UI toolkit, and a full privacy & safety suite.

Built for TOPS Technology as part of an internship contract (Apr 2024).

---

## Features

**Home Feed**
- Scrollable live feed of photo posts, updating in real time via Firestore streams
- Each post shows the author's avatar, username, photo, and caption
- Double-tap to like with a heart-burst animation; view and add comments
- Interactive 3D tilt cards that respond to touch/hover, plus a flip-card insight view
- Bookmark a post, forward it into any chat, or tap the author to open their profile
- Block or report a poster right from the feed

**Stories (24-Hour Moments)**
- Horizontal Stories tray at the top of the feed, grouped per friend
- Create a photo story or a stylized gradient text story
- Full-screen viewer with segmented progress bars, tap-to-navigate, and long-press to pause
- Reply to a friend's story straight into their DM
- See view counts on your own stories; stories auto-expire after 24 hours

**Direct Messaging**
- Real-time 1-on-1 chat with text and photos
- Swipe-to-reply, edit a sent message, or unsend it for everyone
- Long-press to react with emoji (👍 🔥 ✨ 😂 💛)
- Read receipts (double-check) that honor each user's privacy setting
- Live header showing *Online* / *Last seen …* and an animated typing indicator
- Forwarded posts render as rich preview cards; photos open in a zoomable, Hero-animated viewer
- Per-chat Shared Media & Links gallery; block/unblock and open profile from the chat

**Group Chat**
- Create a group with any number of friends
- Sequential message grouping — consecutive messages from the same sender collapse the avatar and name, showing them only at the start and end of each run
- Consistent per-sender color labels, emoji reactions, swipe-to-reply, edit, and unsend
- Pin an important message to the top of the conversation
- Shared Media & Links gallery across the whole group

**Group Info & Admin**
- Rename the group, mute/unmute notifications
- Add or remove members, promote/demote admins, and leave the group
- Member list with online status; tap a member to view their profile

**Public Profiles**
- Any user's profile shows their bio, post grid, and friendship status
- Message (subject to the user's privacy rules), send a friend request, block, or report

**Friends**
- Search and send friend requests
- Manage incoming requests, with a live request-count badge on the bottom nav
- Jump straight into a chat from the friend picker

**Posts**
- Pick a photo from your gallery and add a caption; posts go live instantly
- Edit or delete your own posts; comment with a live comment-count badge
- Revisit everything you've bookmarked on the Saved Posts screen

**Privacy & Safety**
- Toggle online / last-seen visibility and read receipts
- Choose who can message you directly (everyone or friends only)
- Review and unblock blocked accounts
- Report users with a reason; permanently delete your account (with password re-authentication)

**Profile & Account**
- Upload and update your profile picture, display name, and bio
- Toggle dark / light mode (persisted across restarts)
- Switch between four gradient palettes live — the whole app re-themes with an animated transition

**Presence & Notifications**
- Online status and *last seen* tracked automatically via app lifecycle
- Push notifications via Firebase Cloud Messaging, even when the app is closed

**Authentication**
- Email & password sign up / login, with forgot-password email reset
- Session persisted across app restarts
- Auth rollback — the Firebase Auth user is deleted if the Firestore profile write fails during registration

---

## Design System

The app is built on a cohesive, reusable design layer shared across every screen.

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

**Chat widgets** (`vibe_chat_widgets.dart`) — Swipe-to-reply gesture wrapper and reply-target model shared by both DM and group chats.

**Service layer** (`services/vibe_service.dart`) — A single `VibeService` centralizes all Firestore mutations: direct & group messaging (with batched conversation summaries and unread counters), read receipts, message edit/unsend, stories, bookmarks, block/report, privacy settings, group admin, and account deletion.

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
├── homescreen.dart               # Feed (3D cards, stories, like/save/forward)
├── postscreen.dart               # Create / edit a post
├── MyPostScreen.dart             # Your own post history
├── commentsscreen.dart           # Comments on a post
├── saved_posts_screen.dart       # Bookmarked posts
├── stories_screen.dart           # 24-hour Stories tray, composer & viewer
├── forward_post_sheet.dart       # Forward a post into any chat
├── user_profile_screen.dart      # Public profile with block/report
├── profilescreen.dart            # Edit name, photo & bio
├── accountscreen.dart            # Settings, dark mode & palette picker
├── privacy_safety_screen.dart    # Visibility, receipts, blocks, account deletion
├── addfriends.dart               # Discover & add people
├── myfriends.dart                # Incoming friend requests
├── MessageScreen.dart            # DM inbox + group chats entry
├── ChatScreen.dart               # 1-to-1 chat (reactions, receipts, reply, presence)
├── FriendListScreen.dart         # Friend picker to start a DM
├── GroupListScreen.dart          # Group chat inbox
├── GroupChatScreen.dart          # Group chat with sequential grouping & pins
├── CreateGroupScreen.dart        # Create a new group
├── group_info_screen.dart        # Group admin: rename, members, admins, leave
├── shared_media_screen.dart      # Shared media & links gallery (DM + group)
├── services/
│   └── vibe_service.dart         # Central Firestore mutation layer
└── Custom_Widget/
    ├── app_colors.dart           # Palette specs & gradients
    ├── app_theme.dart            # Material 3 themes + VibeThemeColors extension
    ├── app_routes.dart           # SlidePageRoute / FadePageRoute
    ├── vibe_3d.dart              # 3D emblem, tilt / flip / carousel / swipe cards
    ├── vibe_ui.dart              # Shared widgets (header, avatar, glass, etc.)
    ├── vibe_chat_widgets.dart    # Swipe-to-reply wrapper & reply model
    ├── mycustombutton.dart       # GradientButton widget
    └── textfield.dart            # AppTextField widget
```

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

**Firestore collections**

The app uses `Users`, `MyPost`, `Friends`, `chats`, `conversations` (DM summaries + unread counters), `groups` (with a `messages` subcollection), `stories`, `typing`, `notifications`, and `reports`.

**Required Firestore indexes**

Composite indexes are needed for a few queries — Firestore shows a direct "create index" link the first time each screen runs. The main one is:

| Collection | Field 1 | Field 2 |
|------------|---------|---------|
| `groups` | `members` (Array) | `lastMessageTime` (Descending) |

---

## License

This project was built as part of an internship at **TOPS Technology**. All rights reserved.
</content>
