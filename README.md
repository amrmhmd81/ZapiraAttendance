# ZapiraAttendance • حضور الزبيرة

[![Download Android APK](https://img.shields.io/badge/Download_Android_APK-v1.1.0-16A34A?style=for-the-badge&logo=android&logoColor=white)](https://github.com/amrmhmd81/ZapiraAttendance/releases/latest/download/ZapiraAttendance.apk)
[![Open Live Web App](https://img.shields.io/badge/Open_Web_App-Live-5B6CF9?style=for-the-badge&logo=googlechrome&logoColor=white)](https://zapira-attendance-81.web.app)
[![Latest Releases](https://img.shields.io/badge/GitHub_Releases-All_Versions-0F172A?style=for-the-badge&logo=github&logoColor=white)](https://github.com/amrmhmd81/ZapiraAttendance/releases/latest)

A responsive **Flutter (Android & Web)** application for college friends ("Gangs" / "شِلل") to coordinate who is attending college tomorrow via real-time voting, an interactive class calendar, and Firebase push notifications.

## Features

- **Guest System (No Sign-Up / Login) + Cross-Device Sync**: Powered by Firebase Anonymous Authentication — enter your name and join immediately, or use a single-use 6-character **Device Link Code** to share the exact same profile across Android & Web without duplicates.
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
## Free Push Notifications (Cloudflare Workers + FCM — No Credit Card)

- **Live Cloudflare Worker URL:** `https://zapira-attendance-push.zapira-attendance.workers.dev` (already configured as default in `lib/data/services/push_api_service.dart`, with 15-minute Cron Trigger active).

To re-deploy the Worker after editing `cloudflare-worker/src/index.js`:
```powershell
cd cloudflare-worker
npx.cmd -y wrangler deploy
```

To update the Firebase Service Account secret:
```powershell
cd cloudflare-worker
Get-Content "<path-to-service-account.json>" -Raw | npx.cmd -y wrangler secret put FIREBASE_SERVICE_ACCOUNT_JSON
```

*(Optional — Web Push)* Copy your Web Push VAPID key from Firebase Console → Project Settings → Cloud Messaging and pass `--dart-define=FCM_WEB_VAPID_KEY=<YOUR_KEY>` when building Web.

*(Legacy Firebase Cloud Functions v2 code is also kept in `functions/` if you ever upgrade to Blaze.)*
