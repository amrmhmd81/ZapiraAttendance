# ZapiraAttendance • حضور الزبيرة

A responsive **Flutter (Android & Web)** application for college friends ("Gangs" / "شِلل") to coordinate who is attending college tomorrow via real-time voting, an interactive class calendar, and Firebase push notifications.

## Features

- **Guest System (No Sign-Up / Login)**: Powered by Firebase Anonymous Authentication — simply enter your name, pick an avatar color, and create or join a gang.
- **Groups (Gangs / شِلل) & Admin Controls**:
  - Share a 6-character **Invite Code** or **Invite Link** (`https://zapira-attendance-81.web.app/join/<CODE>`).
  - Join requests go directly to the Group Admin for **Approve / Decline**.
  - Admins can manage members (kick members), regenerate invite codes, and edit gang info.
- **Timetable & Interactive Calendar**:
  - Admins add **Lectures (محاضرات)** and **Sections (سكاشن)** as weekly recurring classes or one-time dates.
  - Calendar highlights lecture days, section days, and combined days with distinct colors.
  - Tap any day to inspect classes and squad attendance in **List** or **Grid** view with rounded green (**حضر** / Attending) and red (**محضرش** / Absent) badges.
- **Smart Voting Window & Push Notifications**:
  - Default voting rule: open **1 day before** the class day (fully configurable by Admin: day before, X days before, X hours before class, or always open, plus custom cutoff time).
  - Admin can change the daily group notification time or send an instant reminder.
- **Bilingual & Adaptive**:
  - Full **Arabic (RTL)** & **English (LTR)** localization.
  - **Light**, **Dark**, and **System** theme modes using the soft **Readex Pro** typeface.
  - Responsive layout adapting smoothly from mobile phones to tablets and desktop web (`NavigationBar` ↔ `NavigationRail`, adaptive split calendar).

## Architecture

```text
lib/
├── data/
│   ├── repositories/   # GuestAuthRepository, GroupRepository (Firestore)
│   └── services/       # LocalPrefsService, NotificationService (FCM)
├── domain/
│   ├── models/         # GuestUser, GroupModel, GroupMember, JoinRequest, ClassSession, AttendanceVote
│   └── utils/          # DateKeyUtils, VotingPolicy
├── l10n/               # app_ar.arb, app_en.arb (+ generated AppLocalizations)
└── ui/
    ├── core/           # AppTheme, AppRouter, AppViewModel, shared widgets
    └── features/       # onboarding, groups_hub, group (overview/calendar/members/admin), settings
functions/              # Firebase Cloud Functions v2 (scheduled & event-driven push notifications)
firestore.rules         # Production-grade Firestore Security Rules
```

## Running Locally

```bash
flutter pub get
flutter run -d chrome      # Web
flutter run -d android     # Android
```

## Firebase Backend (`zapira-attendance-81`)

- **Auth**: Anonymous Sign-In enabled.
- **Firestore**: Provisioned in `eur3` with `firestore.rules` and `firestore.indexes.json` deployed.
- **Web Hosting**:
  ```bash
  flutter build web --release
  npx -y firebase-tools@latest deploy --only hosting
  ```
- **Cloud Functions (Push Notifications)** *(requires Firebase Blaze plan)*:
  ```bash
  cd functions && npm install && cd ..
  npx -y firebase-tools@latest deploy --only functions
  ```
