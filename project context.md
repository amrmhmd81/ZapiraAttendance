# Project Context — ZapiraAttendance (حضور الزبيرة)

> Complete architectural, functional, infrastructure, and operational context for **ZapiraAttendance** (`حضور الزبيرة`). Designed so any developer or AI coding assistant can immediately understand the entire system and continue building safely.

---

## 1. Project Identity & Live Endpoints

| Key | Value |
| --- | --- |
| **App Name (EN / AR)** | `ZapiraAttendance` / `حضور الزبيرة` |
| **Flutter Package Name** | `zapira_attendance` (`com.zapira.zapira_attendance`) |
| **Current Version** | `1.2.0+3` (`pubspec.yaml`) |
| **Target Platforms** | Android (APK) & Web (responsive across mobile, tablet, desktop) |
| **GitHub Repository** | `https://github.com/amrmhmd81/ZapiraAttendance` (**Private**, branch: `main`) |
| **Live Web App (Firebase Hosting)** | `https://zapira-attendance-81.web.app` |
| **Direct Latest Android APK URL** | `https://zapira-attendance-push.zapira-attendance.workers.dev/api/app/download-latest` *(works without GitHub login even while repo is Private)* |
| **Cloudflare Worker Base URL** | `https://zapira-attendance-push.zapira-attendance.workers.dev` |
| **Firebase Project ID** | `zapira-attendance-81` (Firestore `(default)` in `eur3`, Spark Free Plan) |
| **Flutter / Dart SDK** | Flutter `3.41.9` (stable), Dart `3.11.5` |

---

## 2. Core Product Design & Implemented Features

### A. Guest Identity & Cross-Device Sync (No Accounts / No Passwords)
- **Zero-Signup Onboarding**: Users only enter a display name and choose an avatar color (`0..7`). Under the hood, Firebase **Anonymous Authentication** (`signInAnonymously`) creates a persistent `uid` stored in `users/{uid}`.
- **Cross-Device Linking (`Device Link Code`)**: To let a user run the same profile on both Android and Web without duplicating their name in a gang:
  - Primary device generates a single-use, 10-minute 6-character code (`POST /api/auth/create-link-code`) and link (`https://zapira-attendance-81.web.app/link/<CODE>`).
  - Secondary device redeems it (`POST /api/auth/redeem-link-code`) via `/link` or `/link/:code` (accessible before onboarding and in Settings), receiving a **Firebase Custom Auth Token** to sign into the exact same `uid` and sync FCM tokens across both devices.

### B. Groups (Gangs / شِلل) & Admin Approval Flow
- Users can create a group (becoming its sole Admin) or join via 6-character invite code or invite link (`https://zapira-attendance-81.web.app/join/<CODE>` or `zapira://join/<CODE>`).
- Joining sends a `pending` join request (`groups/{groupId}/joinRequests/{uid}`) and triggers an instant push notification to the Admin.
- Admin can **Approve** or **Decline** join requests, **Kick** members, **Regenerate** the invite code, or **Delete** the group. Non-admin members can **Leave**.

### C. Timetable, Semesters (Terms), & Paused Periods
- **5 Session Types** (`SessionType` in `lib/domain/models/class_session.dart`):
  1. `lecture` (محاضرة — violet)
  2. `section` (سكشن — sky blue)
  3. `project` (مناقشة مشروع — teal; defaults to specific date)
  4. `midterm` (ميدترم — orange; defaults to specific date)
  5. `finalExam` (فاينال — rose; defaults to specific date)
- **Weekly Recurring vs. One-Time Dates**: Lectures/sections can repeat weekly by ISO weekday (`1=Mon..7=Sun`) or occur on a specific `dateKey` (`YYYY-MM-DD`).
- **Semester Bounds & Paused Periods** (`GroupModel`):
  - Admin configures `termName`, `termStartDateKey`, `termEndDateKey`, and a list of `pausedPeriods` (`{ id, label, startDateKey, endDateKey }`, e.g. midterm week or project discussions).
  - Weekly recurring classes are automatically suppressed outside `[termStartDateKey, termEndDateKey]` and inside any active `pausedPeriod`, while dated special events (projects, midterms, finals) continue normally.
- **Cancel Single-Day Occurrence**: Admin can cancel a recurring session for one specific date only (appends `dateKey` to `session.excludedDates`) from the Calendar tab, and restore cancelled dates from the Admin tab.

### D. Voting Policy, Per-Session Voting, & Class-Free Day Guard
- **Strict Class-Free Day Guard** (`VotingPolicy.evaluate`):
  - If a date has **0 scheduled sessions**, `canVote` is strictly `false` (`VotingBlockReason.noSessions`).
  - Overview tab displays a relaxed "No classes tomorrow!" card and hides voting controls & roster.
  - Calendar tab hides voting controls & roster on class-free days.
  - Admin's "Send Reminder Now" button is disabled (and rejected server-side) when tomorrow has no classes.
  - Both Cloudflare Worker Cron and Android local scheduled reminders skip class-free days.
- **Configurable Voting Windows**:
  - Default: `dayBefore` (voting open ONLY the day preceding the class day, up to `votingCutoffHour:votingCutoffMinute`, default `23:59`).
  - Admin can change mode to `daysBefore`, `hoursBefore` (relative to earliest session start), or `alwaysOpen`.
- **Per-Session Voting**: When a day has multiple sessions, voters can pick specific sessions via `FilterChip` checkboxes (`AttendanceVote.attendedSessionIds`). Partial attendance displays the chosen session titles/count next to the member in the roster.

### E. Calendar, List/Grid Attendance Roster, Ranks, Nudge, & Activity Feed
- **Interactive Calendar** (`TableCalendar`): Highlights days by session type color, splits side-by-side on wide screens (`>= 900px`), and stacks vertically on mobile.
- **List / Grid Roster** (`AttendanceRosterWidget`): Toggleable List/Grid view persisted in `SharedPreferences`. Uses distinct rounded badges:
  - Attending: **`حضر`** (green rounded box) / `Attending`
  - Absent: **`محضرش`** (red rounded box) / `Absent`
  - Not voted: **`لم يصوت`** (neutral rounded box) / `No Vote`
- **Squad Attendance Ranks** (`RankCalculator` + `SquadRanksCard` in Members tab):
  - Computed over real class days in the current term (`termStartDateKey` → today), displaying attendance %, attended/total days, consecutive class-day Streak, progress bar, and Rank Tier (no funny nicknames):
    - **Bronze** (`< 40%`), **Silver** (`40–59%`), **Gold** (`60–79%`), **Platinum** (`80–94%`), **Diamond** (`95%+`).
- **Nudge / Poke** (`POST /api/notify/nudge`): Button next to any pending (`لم يصوت`) member when voting is open. Sends a localized FCM push with a server-enforced **1-hour cooldown** per sender/target/date.
- **Mini Activity Feed** (`groups/{groupId}/activities`): Compact card on Overview tab showing recent votes and status changes (e.g., `حضر ← محضرش`).

### F. Free Push Notifications & In-App Auto-Updater (GitHub Releases)
- **Zero-Cost Push Architecture (No Firebase Blaze required)**:
  - Uses **FCM HTTP v1 API** (free on Firebase Spark) orchestrated by a **Cloudflare Worker** (`cloudflare-worker/src/index.js`, free tier: 100k req/day + free 15-minute Cron triggers) using pure Web Crypto RS256 OAuth2 & Firebase JWKS ID token verification.
  - **Android Offline Backup**: `NotificationService.syncGroupClassReminders` schedules local one-shot notifications via `flutter_local_notifications` + `timezone` for the next 14 days *only* on evenings preceding actual class days.
  - **Web Push**: Public VAPID key configured in `NotificationService`, background handler in `web/firebase-messaging-sw.js`, foreground SnackBar in `lib/main.dart`.
- **In-App Auto-Updater & Force Update**:
  - `AppUpdateService` queries `GET /api/app/latest-release` on Android startup and manually via Settings.
  - Compares semver against `PackageInfo.fromPlatform().version`.
  - If `forceUpdate == true` (via `[FORCE]` in release notes) OR `currentVersion < minSupportedVersion` (`MIN_APP_VERSION` in `wrangler.toml`), `AppUpdateDialog` blocks dismissal (`PopScope(canPop: false)`) and hides the "Later" button.
  - On Android, streams the `.apk` from `/api/app/download-apk?assetId=...` with a 0–100% progress bar and launches the native Android installer via `open_filex` (`REQUEST_INSTALL_PACKAGES`).
  - Cloudflare Worker Cron checks for newly published GitHub Releases every 15 minutes against `appMeta/latestRelease` and automatically broadcasts an update push notification to all users.

### G. Styling, Branding, & Localization
- **Font**: Soft geometric `Readex Pro` (`google_fonts`) for both Arabic and English.
- **Themes**: Light, Dark, and System modes (`AppTheme`).
- **Localization**: Full Arabic (RTL, default) & English (LTR) via `flutter_localizations` + `l10n.yaml` (`lib/l10n/app_ar.arb`, `lib/l10n/app_en.arb`).
- **Responsive Shell**: `NavigationBar` (`< 720px`) ↔ `NavigationRail` (`>= 720px`, extended `>= 1060px`).
- **Logo**: Custom symbol-only icon (no text/letters: indigo-to-sky gradient, white rounded calendar + friend silhouettes + emerald checkmark) at `assets/images/app_logo.png`, applied to all Android `mipmap-*` and Web icons.

---

## 3. Repository & Codebase Structure

```text
.
├── assets/images/app_logo.png          # Custom symbol-only app logo (512x512)
├── cloudflare-worker/
│   ├── package.json
│   ├── wrangler.toml                   # Vars (FIREBASE_PROJECT_ID, WEB_APP_URL, GITHUB_REPO, MIN_APP_VERSION) + */15 cron
│   └── src/index.js                    # Free Edge Push Server, Custom Token Linker, GitHub Release Proxy, Cron
├── functions/                          # Legacy Firebase Cloud Functions v2 (unused on Spark; kept for reference)
├── android/                            # Android config (google-services.json, minSdk 23, desugaring, deep links, REQUEST_INSTALL_PACKAGES)
├── web/                                # index.html (legacy SW cleanup), manifest.json, firebase-messaging-sw.js, icons/
├── firebase.json                       # Auth (anonymous), Firestore (eur3), Hosting (no-cache headers + SPA rewrites)
├── .firebaserc                         # Default project: zapira-attendance-81
├── firestore.rules                     # Strict RBAC & schema validation rules (deployed)
├── firestore.indexes.json              # Composite indexes (deployed)
├── l10n.yaml                           # Output dir: lib/l10n/generated, nullable-getter: false
├── lib/
│   ├── main.dart                       # Bootstrap, MultiProvider, GoRouter, Web foreground push SnackBar
│   ├── firebase_options.dart           # Generated Android & Web FirebaseOptions
│   ├── data/
│   │   ├── repositories/
│   │   │   ├── guest_auth_repository.dart
│   │   │   └── group_repository.dart
│   │   └── services/
│   │       ├── local_prefs_service.dart
│   │       ├── notification_service.dart
│   │       ├── push_api_service.dart
│   │       ├── app_update_service.dart
│   │       ├── apk_installer_io.dart
│   │       └── apk_installer_stub.dart
│   ├── domain/
│   │   ├── models/                     # GuestUser, GroupModel (+PausedPeriod), GroupMember, JoinRequest, ClassSession, AttendanceVote, ActivityEvent
│   │   └── utils/                      # DateKeyUtils, VotingPolicy, RankCalculator
│   ├── l10n/                           # app_ar.arb, app_en.arb, generated/
│   └── ui/
│       ├── core/
│       │   ├── routing/app_router.dart
│       │   ├── theme/app_theme.dart
│       │   ├── view_models/app_view_model.dart
│       │   └── widgets/                # AppLogo, AppUpdateDialog, AttendanceBadge, MemberAvatar, SessionTypeStyle
│       └── features/
│           ├── onboarding/views/guest_onboarding_screen.dart
│           ├── link_device/views/link_device_screen.dart
│           ├── groups_hub/views/       # groups_hub_screen.dart, join_group_screen.dart
│           ├── settings/views/settings_screen.dart
│           └── group/
│               ├── view_models/group_detail_view_model.dart
│               ├── views/              # group_workspace_screen.dart, overview_tab.dart, calendar_tab.dart, members_tab.dart, admin_tab.dart
│               └── widgets/            # attendance_roster_widget.dart, session_editor_dialog.dart, squad_ranks_card.dart
└── test/
    ├── voting_policy_test.dart         # Unit tests: VotingPolicy, semver, invite/link codes, pausedPeriods, RankCalculator
    └── widget_test.dart                # Widget tests: Arabic حضر/محضرش & English Attending/Absent badges
```

---

## 4. Firestore Schema & Security Rules Summary

All client access requires `request.auth != null` (Anonymous Auth or linked Custom Token). Unmatched collections default to `allow read, write: if false;`.

| Collection Path | Access Control | Key Fields |
| --- | --- | --- |
| `users/{uid}` | Strictly owner (`uid == auth.uid`) | `displayName`, `avatarColor`, `fcmTokens` (<=10), `locale` (`ar`\|`en`), `pendingGroupIds` (<=20), `createdAt`, `updatedAt` |
| `inviteCodes/{code}` | `get`: any auth user; `list`: denied; write: group admin | `groupId`, `groupName`, `adminId`, `createdAt` |
| `groups/{groupId}` | `read`: `auth.uid in memberIds`; `update`: admin (or non-admin self-removal only); `delete`: admin | `name`, `description`, `adminId`, `inviteCode`, `memberIds` (<=200), notification/voting settings, optional `termName`, `termStartDateKey`, `termEndDateKey`, `pausedPeriods` (<=20) |
| `groups/{groupId}/members/{uid}` | `read`: members; `create`: admin; `update`: own `displayName`/`avatarColor`; `delete`: admin or self-leave | `uid`, `displayName`, `avatarColor`, `role` (`admin`\|`member`), `joinedAt` |
| `groups/{groupId}/joinRequests/{uid}` | `get`: admin or requester; `list`: admin; `create`: non-member self (`pending`); `update`: admin approve/reject or self resubmit | `uid`, `displayName`, `avatarColor`, `status`, `message`, `createdAt`, `reviewedAt` |
| `groups/{groupId}/sessions/{sessionId}` | `read`: members; write: admin only | `title`, `type` (`lecture`\|`section`\|`project`\|`midterm`\|`finalExam`), `location`, `isRecurring`, `weekday`, `dateKey`, `startDateKey`, `endDateKey`, `excludedDates` (<=100), `startMinutes`, `endMinutes`, `createdBy`, `createdAt` |
| `groups/{groupId}/votes/{dateKey}_{uid}` | `read`: members; write: own doc ID `${dateKey}_${uid}` | `dateKey`, `uid`, `displayName`, `status` (`attending`\|`absent`), `note`, optional `attendedSessionIds` (<=30), `updatedAt` |
| `groups/{groupId}/activities/{id}` | `read`: members; `create`: member for own `uid`; immutable | `uid`, `displayName`, `avatarColor`, `dateKey`, `fromStatus`, `toStatus`, `createdAt` |
| `groups/{groupId}/reminders/{id}` | `read`: members; `create`: admin; immutable | `title`, `body`, `dateKey`, `createdBy`, `createdAt` |
| `deviceLinkCodes/{code}` | **Client denied** (Worker Service Account only) | `uid`, `createdAtMs`, `expiresAtMs` (10 min, deleted on redeem) |
| `appMeta/latestRelease` | **Client denied** (Worker Service Account only) | `tag`, `version`, `updatedAtMs` |
| `nudgeLogs/{key}` | **Client denied** (Worker Service Account only) | `lastNudgedAtMs` (1-hour cooldown tracker) |

---

## 5. Cloudflare Worker API & Secrets

- **Worker Name**: `zapira-attendance-push` (`cloudflare-worker/src/index.js`)
- **Cron Schedule**: `*/15 * * * *` (runs `runScheduledDailyReminders` + `checkAndBroadcastNewRelease`)
- **Environment Vars (`wrangler.toml`)**:
  - `FIREBASE_PROJECT_ID = "zapira-attendance-81"`
  - `WEB_APP_URL = "https://zapira-attendance-81.web.app"`
  - `GITHUB_REPO = "amrmhmd81/ZapiraAttendance"`
  - `MIN_APP_VERSION = "1.2.0"`
- **Encrypted Secrets (stored in Cloudflare, NEVER committed to Git)**:
  - `FIREBASE_SERVICE_ACCOUNT_JSON` — Firebase Admin SDK service account JSON (used for Firestore REST, FCM HTTP v1, and signing Custom Auth Tokens).
  - `GITHUB_TOKEN` — GitHub token for reading Private repo releases & streaming APK assets.

### HTTP Routes
- `GET /health` — Health check (`{"ok":true,"service":"zapira-attendance-push"}`).
- `GET /api/app/latest-release` — Returns latest GitHub Release metadata, `apkUrl`, `directDownloadUrl`, `minSupportedVersion`, and `forceUpdate`.
- `GET /api/app/download-apk?assetId=<id>` — Streams a specific GitHub release APK asset.
- `GET /api/app/download-latest` — Resolves and streams the latest GitHub release APK directly (no GitHub auth required for end users).
- `POST /api/auth/redeem-link-code` — Public; consumes single-use 6-char code and returns Firebase `customToken`.
- `POST /api/auth/create-link-code` *(Bearer Firebase ID Token)* — Creates 10-minute single-use device link code.
- `POST /api/notify/join-request` *(Bearer)* — Verifies pending request in Firestore, notifies group Admin.
- `POST /api/notify/join-result` *(Bearer, Admin)* — Notifies requester of approval/rejection.
- `POST /api/notify/reminder` *(Bearer, Admin)* — Verifies target date has classes, broadcasts reminder to all members.
- `POST /api/notify/nudge` *(Bearer, Member)* — Enforces 1h cooldown, nudges a non-voting group member.

---

## 6. Build, Test, & Deployment Commands (Windows PowerShell)

### Important Local Environment Notes
1. **JDK 21 for Android Builds**: System default Java on this machine is OpenJDK 25, while Gradle 8.14 requires JDK 17–21. Eclipse Temurin JDK 21 is installed at `C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot` and configured in Flutter (`flutter config --jdk-dir`). Set `$env:JAVA_HOME` to JDK 21 before running `flutter build apk`.
2. **PowerShell `npx`**: PowerShell execution policy blocks `npx.ps1`; always use `npx.cmd`.
3. **Windows `flutter test` with Apostrophe in Path**: If the local folder name contains an apostrophe (`Who's in`), Flutter's generated test listener hits a Dart string-escaping bug. Run tests cleanly via a temporary junction:
   ```powershell
   $link = Join-Path $env:TEMP 'zapira_test_link'
   cmd /c mklink /J "$link" (Get-Location).Path
   Push-Location $link; flutter test; Pop-Location
   cmd /c rmdir "$link"
   ```
4. **Web Cache Strategy**: Always build Web with `--pwa-strategy=none` so Flutter's legacy PWA service worker never caches stale `main.dart.js` bundles (`firebase-messaging-sw.js` remains intact for Web Push).

### Common Commands
```powershell
# 1. Dependencies, Localization, Analysis
flutter pub get
flutter analyze

# 2. Build & Deploy Web (Firebase Hosting)
flutter build web --release --pwa-strategy=none
npx.cmd -y firebase-tools@latest deploy --only hosting --project zapira-attendance-81 --non-interactive

# 3. Deploy Firestore Rules / Indexes
npx.cmd -y firebase-tools@latest deploy --only firestore:rules --project zapira-attendance-81 --non-interactive

# 4. Deploy Cloudflare Worker
Set-Location cloudflare-worker
npx.cmd -y wrangler deploy

# 5. Build Android APK & Publish New GitHub Release (e.g. v1.3.0)
$jdk = 'C:\Program Files\Eclipse Adoptium\jdk-21.0.13.10002-hotspot'
$env:JAVA_HOME = $jdk; $env:Path = "$jdk\bin;$env:Path"
flutter build apk --release
Copy-Item "build\app\outputs\flutter-apk\app-release.apk" "build\app\outputs\flutter-apk\ZapiraAttendance.apk" -Force
# Include [FORCE] in notes (or bump MIN_APP_VERSION in wrangler.toml) to enforce a mandatory update:
gh release create v1.3.0 "build\app\outputs\flutter-apk\ZapiraAttendance.apk" --title "ZapiraAttendance v1.3.0 (حضور الزبيرة)" --notes "[FORCE] Release notes..." --latest
```

---

## 7. Product Decisions & Constraints to Preserve

- **Keep local workspace and GitHub (`origin/main`) synchronized** after every change.
- **No traditional login/accounts**: Always preserve the frictionless Guest + Device Link Code model.
- **Strict Arabic status labels**: Attending badge must remain **`حضر`** (green rounded box), Absent must remain **`محضرش`** (red rounded box).
- **App Logo**: Must remain **symbol-only** (no text, letters, or numbers).
- **Squad Stats**: Use **Rank Tiers** (Bronze → Silver → Gold → Platinum → Diamond) rather than humorous nicknames.
- **Intentionally excluded features** (explicitly declined by project owner): WhatsApp summary share button, Co-Admin / Admin transfer, pinned day announcements, subject absence deprivation counter, QR code scanner.
- **Firestore Security Rules**: Always maintain strict `firestore.rules` alignment when adding fields or subcollections (use `firestore-rules-author` when authoring rules).
