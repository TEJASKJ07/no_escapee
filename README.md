# NoEscapee

![Flutter](https://img.shields.io/badge/Flutter-3.50+-02569B?logo=flutter&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Android-3DDC84?logo=android&logoColor=white)
![Backend](https://img.shields.io/badge/Backend-Firebase-FFCA28?logo=firebase&logoColor=black)
![License](https://img.shields.io/badge/License-MIT-blue)

A native Android deadline tracker built with Flutter and Firebase that aggregates assignments from your LMS, Microsoft Teams, and Turnitin — and keeps firing priority notifications until you mark the work done.

---

## Features

- **Unified Deadline Feed:** Consolidates assignments, quizzes, and submissions from LMS `.ics` feeds and forwarded Teams/Turnitin assignment emails into one priority-sorted list.
- **Live Urgency Tracking:** Overdue banners, source badges (`LMS`, `Teams`, `Turnitin`), filter chips, live countdown timers, and quick swipe-to-delete with undo.
- **Persistent Priority Alerts *(in progress)*:** Escalating local notifications paired with ongoing banners, a **Mark Done** notification action, and scheduled re-posting so alerts do not silently vanish before submission.
- **Cloud-Synced State *(in progress)*:** Deduplicated Firestore storage keyed by external event UID so repeated syncs update deadlines without resetting completed tasks.
- **Instant Push Wakeups *(in progress)*:** High-priority FCM data messages notify the device as soon as a new webhook assignment lands.

---

## Architecture

```mermaid
flowchart LR
    LMS[LMS .ics Feed] -->|Every 3h| Sync[Cloud Function: syncLms]
    Teams[Teams / Turnitin Emails] -->|Forward Rule| Hook[Cloud Function: emailWebhook]
    Sync --> DB[(Cloud Firestore)]
    Hook --> DB
    Hook --> FCM[Firebase Cloud Messaging]
    DB -->|Live Stream| App[NoEscapee Android App]
    FCM -->|Background Wake| App
    App --> Alarm[flutter_local_notifications Engine]
```

| Layer | Technology | Responsibility |
| :--- | :--- | :--- |
| **Client UI** | Flutter (Dart, Material 3) | Native Android interface, filtering, countdowns, and manual task entry |
| **Local Alarms** | `flutter_local_notifications` | Exact scheduling, boot recovery, ongoing alerts, and **Mark Done** actions |
| **Push** | `firebase_messaging` | Delivers high-priority data payloads for newly ingested assignments |
| **Database & Auth** | Cloud Firestore, Firebase Auth | Per-user deadline storage (`users/{uid}/deadlines/{id}`) and real-time sync |
| **Ingestion Backend** | Firebase Cloud Functions v2 (Node.js), `node-ical` | Scheduled `.ics` parsing and inbound email webhook ingestion |

---

## Project Structure

```text
no_escapee/
├── lib/
│   ├── main.dart                     # App entry point & theme
│   ├── models/
│   │   └── deadline.dart             # Core model, enums, countdown formatters
│   ├── data/
│   │   └── mock_deadlines.dart       # Local mock dataset for UI development
│   ├── screens/
│   │   └── home_screen.dart          # Main dashboard, urgent banner, filters
│   ├── widgets/
│   │   ├── deadline_card.dart        # Priority card with completion toggle
│   │   └── add_deadline_sheet.dart   # Manual task creation bottom sheet
│   └── services/
│       ├── auth_service.dart         # Firebase Authentication wrapper
│       ├── firestore_service.dart    # Firestore streams & CRUD operations
│       ├── notification_service.dart # Escalation ladder & cancel logic
│       └── messaging_service.dart    # FCM setup & background handler
├── functions/
│   ├── index.js                      # Cloud Functions exports
│   ├── .env.example                  # Required environment variables template
│   └── src/
│       ├── syncLms.js                # Scheduled .ics feed parser
│       ├── emailWebhook.js           # Inbound Teams/Turnitin webhook
│       └── fcm.js                    # High-priority FCM dispatch helper
├── firestore.rules                   # Firestore access control rules
├── analysis_options.yaml             # Dart/Flutter lint configuration
├── .editorconfig                     # Formatting consistency across editors
└── README.md
```

---

## Getting Started

### Prerequisites

- **Flutter SDK** 3.50+
- **Android SDK** command-line tools (e.g., `C:\Android\Sdk` on Windows) and JDK 17
- **Physical Android device** with USB debugging enabled *(recommended over an emulator for testing exact alarms, reboot recovery, and battery settings)*
- **Node.js** & **Firebase CLI** (`firebase-tools`) *(required when deploying Cloud Functions)*

### 1. Clone & Install Flutter Dependencies

```powershell
git clone [https://github.com/TEJASKJ07/no_escapee.git](https://github.com/TEJASKJ07/no_escapee.git)
cd no_escapee
flutter pub get
```

### 2. Run the UI Locally (Mock Data Stage)

```powershell
flutter run
```

### 3. Configure Firebase (Backend Stage)

1. Create a Firebase project and enable **Authentication**, **Cloud Firestore**, and **Cloud Messaging**.
2. Generate local Firebase config files (these are gitignored):
   ```powershell
   flutterfire configure
   ```
3. Initialize Firestore rules and Cloud Functions configs, then install backend packages:
   ```powershell
   firebase init firestore functions
   Push-Location functions
   npm install firebase-admin firebase-functions node-ical
   Pop-Location
   ```
4. Copy `functions/.env.example` to `functions/.env` and set a strong `WEBHOOK_SECRET`.
5. Deploy Cloud Functions and rules (requires the Firebase Blaze plan for Cloud Scheduler and outbound fetches):
   ```powershell
   firebase deploy --only firestore:rules,functions
   ```

---

## Platform Constraints & Design Decisions

- **Microsoft Teams API access:** Direct assignment access via Microsoft Graph (`EduAssignments.ReadBasic`) typically requires university IT admin consent. NoEscapee avoids that blocker by ingesting forwarded assignment notification emails through an authenticated webhook.
- **Android 14+ notification behavior:** Users can swipe away `setOngoing(true)` notifications on Android 14 (API 34+). To keep critical deadlines active, the alarm engine combines scheduled repeats with re-posting until the task's `isDone` flag turns `true`.
- **Full-screen alerts & battery optimization:** On Android 14+, non-calling/alarm apps usually need manual user opt-in for **Manage full screen intents** and unrestricted battery access for reliable wakeups.
- **Alarm scheduling window:** Android caps concurrent scheduled alarms (~500 per app), so local scheduling targets deadlines within the next 7–14 days rather than the full semester.

---

## Roadmap

- [x] Dark-mode Material 3 UI with mock data, live countdowns, filters, and manual entry
- [ ] Settings & source configuration screen (`.ics` URL, alert intervals, permission toggles)
- [ ] Firebase Auth + live `FirestoreService` stream integration
- [ ] `NotificationService` escalation ladder with **Mark Done** action button
- [ ] Scheduled `syncLms` Cloud Function and authenticated Teams/Turnitin webhook
- [ ] FCM background handler for instant sync on newly arriving tasks

---

## Security

- Never commit `.env` files, `*-firebase-adminsdk-*.json` service accounts, Android keystores (`*.jks`, `*.keystore`), or `android/key.properties`.
- Restrict `firestore.rules` so users can only read and write documents under their own `users/{uid}` path.
- Protect `emailWebhook` with a shared secret header (`WEBHOOK_SECRET`) validated on every incoming request.

---

## License

MIT License — see [LICENSE](LICENSE) for details.

Maintained by **Tejas Karthik Jayachandran** ([@TEJASKJ07](https://github.com/TEJASKJ07)).s