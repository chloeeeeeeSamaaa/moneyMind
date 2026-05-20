# MoneyMind – Project Documentation

---

## 1. Title Page

| | |
|---|---|
| **Project Title** | MoneyMind – Journal & Financial Goal Tracker |
| **Course Name** | *(Fill in your course name)* |
| **Instructor** | *(Fill in your instructor's name)* |
| **Group Members** | Hayian Requina *(add others if applicable)* |
| **Version** | 1.0.0 |
| **Platform** | Android & iOS (Flutter) |

---

## 2. Abstract / Executive Summary

**MoneyMind** is a mobile application built with Flutter that combines personal finance tracking, goal-setting, journaling, and bill reminders into a single offline-first platform. The application is designed for individuals who want a simple but powerful tool to manage their financial life while also maintaining a habit of daily journaling and emotional self-reflection.

The system is powered by **Firebase** for cloud authentication and real-time data synchronization, **Hive** for local offline storage, and a built-in **AI Summary Engine** that generates personalized financial and behavioral insights by analyzing the user's transaction history, savings goals, and journal entries — entirely on-device, without any external API calls.

**Key outcomes:**
- Users can track income and expenses across categories with full offline support
- Financial goals are monitored with visual progress bars and deadline tracking
- A mood-aware journal enables users to reflect on emotions alongside financial decisions
- Bill reminders with local notifications ensure users never miss a payment
- An AI-driven Insights screen provides personalized analysis of spending habits, savings rate, goal progress, and mood patterns
- All data syncs automatically to Firestore when internet connectivity is restored

---

## 3. Introduction

### 3.1 Background of the Study

Many individuals, particularly young professionals and students, struggle to manage their personal finances effectively. The absence of a unified tool that combines expense tracking, goal planning, journaling, and bill reminders forces users to rely on multiple disconnected applications. This fragmentation results in poor financial habits, missed bills, and a lack of awareness about the emotional drivers behind spending behavior.

MoneyMind addresses this gap by integrating all core personal finance activities — tracking, goal-setting, reflection, and planning — into a single, intuitive mobile application. By linking financial data with journal entries, the application surfaces patterns that traditional finance apps miss: for instance, detecting that a user tends to overspend during periods of stress or negative mood, or that their savings rate has improved alongside a streak of motivated journal entries.

The application is built for the Philippine market as its primary audience (default currency: Philippine Peso ₱), though it supports 9 international currencies including USD, EUR, GBP, JPY, CAD, AUD, SGD, and MYR.

### 3.2 Objectives

**General Objective:**
To design and develop a cross-platform mobile application that helps users track finances, set savings goals, journal daily experiences, manage bill reminders, and receive AI-generated financial insights — all with full offline-first support.

**Specific Objectives:**
1. Implement a secure authentication system supporting both email/password and Google Sign-In via Firebase Authentication
2. Build an offline-first data layer using Hive local database, with automatic Firestore synchronization when connectivity is restored
3. Develop a transaction management module for recording income and expense entries by category
4. Create a goal tracking module with progress visualization, deadline monitoring, and image customization
5. Build a mood-tagged journal module that captures daily reflections and links emotional states to financial behavior
6. Implement a bill reminder system with scheduled local notifications using Android Alarm Manager
7. Develop a local AI engine that analyzes user data to generate personalized financial and behavioral insights without relying on external AI APIs
8. Support dynamic currency switching with immediate UI propagation across all screens

### 3.3 Scope and Limitations

**What the system can do:**
- User registration and login via email/password and Google Sign-In
- Add, edit, and delete income and expense transactions with category tagging
- Create and track savings goals with target amounts, deadlines, and progress photos
- Write daily journal entries with mood selection (Happy, Calm, Neutral, Worried, Sad, Frustrated)
- Add bill reminders with recurring support (monthly, weekly, yearly) and configurable reminder lead times (1–7 days)
- View analytics charts (income vs. expense trends, category breakdown, monthly balance)
- Receive personalized financial and behavioral insights via the AI Insights screen
- Operate fully offline — all data is stored locally in Hive and synced to Firestore when internet is available
- Offline edits and deletes are queued as pending operations and applied to Firestore on reconnection
- Switch between light and dark mode
- Change the currency symbol globally across the entire app

**What it cannot do:**
- Connect to external bank accounts or payment gateways
- Access real-time stock prices or investment data
- Execute financial transactions or payments
- Use cloud-based AI/LLM models (insights are generated locally using rule-based logic)
- Send push notifications to other users
- Support web or desktop platforms (mobile only)
- Store or compress goal/profile images on cloud storage (images are stored locally on device)

---

## 4. System Architecture

### 4.1 Overall Architecture Diagram

```
┌─────────────────────────────────────────────────────────┐
│                   FLUTTER MOBILE APP                     │
│                                                         │
│  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────┐ │
│  │Dashboard │  │ Finance  │  │  Goals   │  │Journal │ │
│  │ Screen   │  │ Screen   │  │  Screen  │  │ Screen │ │
│  └────┬─────┘  └────┬─────┘  └────┬─────┘  └───┬────┘ │
│       │              │              │              │      │
│  ┌────▼──────────────▼──────────────▼──────────────▼──┐ │
│  │              PROVIDER LAYER (State Management)      │ │
│  │  AuthProvider │ TransactionProvider │ GoalProvider  │ │
│  │  JournalProvider │ BillProvider │ CurrencyProvider  │ │
│  └────┬──────────────────────────────────────┬─────────┘ │
│       │                                        │           │
│  ┌────▼───────────────┐          ┌─────────────▼────────┐ │
│  │  LOCAL LAYER        │          │    SYNC LAYER         │ │
│  │  Hive Database      │◄────────►│    SyncManager        │ │
│  │  (offline-first)    │          │  ConnectivityService  │ │
│  └─────────────────────┘          └─────────────┬────────┘ │
│                                                  │           │
└──────────────────────────────────────────────────│───────────┘
                                                   │
                              ┌────────────────────▼──────────────┐
                              │         FIREBASE CLOUD              │
                              │                                     │
                              │  ┌─────────────────────────────┐  │
                              │  │   Firebase Authentication    │  │
                              │  │  (Email/Password + Google)   │  │
                              │  └─────────────────────────────┘  │
                              │  ┌─────────────────────────────┐  │
                              │  │      Cloud Firestore         │  │
                              │  │  transactions │ goals        │  │
                              │  │  journals │ bill_reminders   │  │
                              │  │  users                       │  │
                              │  └─────────────────────────────┘  │
                              └─────────────────────────────────────┘

                    ┌─────────────────────────────────────┐
                    │        ON-DEVICE AI ENGINE           │
                    │       (AiSummaryEngine.dart)         │
                    │  Mood Analysis │ Finance Analysis    │
                    │  Goal Analysis │ Behavior Patterns   │
                    └─────────────────────────────────────┘
```

### 4.2 Architecture Explanation

**Offline-First Pattern:**
Every user action (add, edit, delete) writes to the local **Hive** database first, ensuring instant UI feedback with no network dependency. Each record carries a `synced` boolean flag. When the user is online, data is simultaneously uploaded to **Firestore**. When offline, records remain in Hive with `synced: false`.

**SyncManager:**
A singleton service (`SyncManager`) listens to `ConnectivityService.onStatusChanged`. When the device reconnects, it runs `triggerSync()` in two phases:
1. **Phase 1** — Flush new unsynced records (`synced: false`) to Firestore via `addTransaction`, `addGoal`, `addJournal`, `addBill`
2. **Phase 2** — Apply queued pending operations (offline edits and deletes) from the `pending_ops` Hive box to Firestore via `updateJournal`, `updateGoal`, `updateBill`, `deleteBill`, etc.

**Provider Layer:**
State management uses the **Provider** package. Each domain has a dedicated `ChangeNotifier` provider. The `CurrencyProvider` is watched by all currency-displaying screens, so changing the symbol in Profile Settings immediately propagates to every balance, goal, bill, and transaction amount across the app.

**AI Engine:**
The `AiSummaryEngine` runs entirely on-device. It analyzes the last 7 journal entries for mood patterns, calculates the current month's savings rate from transactions, checks goal progress percentages and deadlines, and identifies top spending categories. The output is a natural-language paragraph summary plus quick insight cards displayed in the Insights screen.

---

## 5. System Design

### 5.1 Use Case Diagram

```
                        ┌──────────────┐
                        │     User     │
                        └──────┬───────┘
                               │
            ┌──────────────────┼──────────────────────┐
            │                  │                       │
     ┌──────▼──────┐   ┌───────▼──────┐    ┌──────────▼──────┐
     │  Auth        │   │   Finance    │    │    Goals         │
     │  - Register  │   │ - Add Tx     │    │  - Create Goal   │
     │  - Login     │   │ - Edit Tx    │    │  - Add Funds     │
     │  - Google    │   │ - Delete Tx  │    │  - Edit Goal     │
     │  - Logout    │   │ - View Txs   │    │  - Delete Goal   │
     └─────────────┘   │ - Analytics  │    │  - View Progress │
                        └─────────────┘    └─────────────────┘
            │                  │                       │
     ┌──────▼──────┐   ┌───────▼──────┐    ┌──────────▼──────┐
     │  Journal     │   │    Bills     │    │    Insights      │
     │  - Write     │   │ - Add Bill   │    │  - View Summary  │
     │  - Edit      │   │ - Edit Bill  │    │  - Quick Stats   │
     │  - Delete    │   │ - Mark Paid  │    │  - Financial Tips│
     │  - Mood Tag  │   │ - Delete     │    │  - Refresh       │
     └─────────────┘   │ - Reminders  │    └─────────────────┘
                        └─────────────┘
            │
     ┌──────▼──────┐
     │  Profile     │
     │  - Edit Name │
     │  - Change Pw │
     │  - Currency  │
     │  - Dark Mode │
     │  - Reminders │
     └─────────────┘
```

### 5.2 Data Flow Diagram (DFD)

**Level 0 – Context Diagram:**
```
[User] ──── input / interaction ────► [MoneyMind App] ──── sync ────► [Firebase Cloud]
  ▲                                          │
  └──────── display / feedback ─────────────┘
```

**Level 1 – Main Processes:**
```
User Input
    │
    ▼
[1.0 Authentication]──► Firebase Auth ──► User Session
    │
    ▼
[2.0 Data Entry] ─► [Hive Local DB] ◄──► [3.0 Sync Manager] ──► Firestore
    │                      │
    ▼                      ▼
[4.0 Analytics]    [5.0 AI Engine]
    │                      │
    ▼                      ▼
  Charts              Insight Text
    │                      │
    └──────────┬───────────┘
               ▼
           [Dashboard / Screens]
               │
               ▼
            [User Display]
```

### 5.3 Database Design

#### Firebase Firestore Structure

**Collection: `users`**
```
users/{uid}
  ├── uid: String
  ├── fullName: String
  ├── email: String
  ├── profileImage: String (local file path)
  ├── createdAt: Timestamp
  ├── totalSavings: Number
  └── reminderEnabled: Boolean
```

**Collection: `transactions`**
```
transactions/{docId}
  ├── uid: String (owner)
  ├── type: String ("income" | "expense")
  ├── amount: Number
  ├── category: String
  ├── note: String
  └── createdAt: Timestamp
```

**Collection: `goals`**
```
goals/{docId}
  ├── uid: String
  ├── title: String
  ├── targetAmount: Number
  ├── savedAmount: Number
  ├── goalImage: String (local path)
  ├── deadline: Timestamp
  └── createdAt: Timestamp
```

**Collection: `journals`**
```
journals/{docId}
  ├── uid: String
  ├── title: String
  ├── content: String
  ├── mood: String (emoji + label, e.g. "😊 Happy")
  └── createdAt: Timestamp
```

**Collection: `bill_reminders`**
```
bill_reminders/{docId}
  ├── uid: String
  ├── name: String
  ├── amount: Number
  ├── dueDate: Timestamp
  ├── category: String
  ├── isRecurring: Boolean
  ├── recurringType: String ("monthly" | "weekly" | "yearly")
  ├── isPaid: Boolean
  ├── paidAt: Timestamp?
  ├── reminderDays: Number (1–7)
  ├── notes: String
  ├── colorValue: Number (ARGB int)
  └── createdAt: Timestamp
```

#### Hive Local Database (Offline Layer)
Each Hive box mirrors the Firestore structure as JSON strings, with an additional `synced: Boolean` field. A `pending_ops` box stores queued offline operations (update/delete) as `{collection, operation, docId, data}` entries.

| Box Name | Contents |
|---|---|
| `transactions` | Income/expense records |
| `goals` | Savings goal records |
| `journals` | Journal entries |
| `bills` | Bill reminder records |
| `pending_ops` | Offline edit/delete queue |
| `sync_queue` | Retryable upload tasks |

### 5.4 UI/UX Design

The app uses a consistent design language built on:
- **Font:** Poppins (Regular, Medium, SemiBold, Bold)
- **Primary color:** `#6C5CE7` (purple)
- **Theme:** Full dark/light mode via `ThemeExtension<AppColors>` with `context.colors` for all dynamic colors
- **Animations:** Lottie JSON files for loading, success, empty states, and the piggy bank mascot
- **Navigation:** Bottom navigation bar with 5 tabs — Dashboard, Finance, Goals, Journal, Profile

**Screen inventory:**
| Screen | Description |
|---|---|
| Login / Register | Auth screens with email and Google Sign-In |
| Dashboard | Overview with balance card, quick actions, upcoming bills, recent goals and transactions |
| Finance Screen | Transaction list with monthly navigation and income/expense summary |
| Add Transaction | Form to log income or expense with category selection |
| Goals Screen | Goal cards with progress bars |
| Add/Edit Goal | Form with image picker, amount, deadline |
| Goal Detail | Full goal view with funding history and full-screen image |
| Journal Screen | Calendar + journal list with mood indicators |
| Add/Edit Journal | Rich text journal entry with mood picker |
| Bills Screen | Upcoming/Paid tabs with stats bar and dismissible cards |
| Add/Edit Bill | Full bill form with category, color, recurring, reminder settings |
| Analytics Screen | Charts: bar (monthly trend), pie (category), line (balance history) |
| Insights Screen | AI-generated paragraph summary + quick insight cards + financial tips |
| Profile Screen | Account settings, currency picker, dark mode toggle, notification time |

---

## 6. Development Process

### 6.1 Methodology Used

The project followed an **Iterative / Agile** development methodology. Features were developed and tested in vertical slices (one complete feature at a time), with each iteration delivering a working, testable increment:

1. **Iteration 1** — Authentication (login, register, Google Sign-In), Hive setup, basic navigation
2. **Iteration 2** — Transaction module with Firestore sync and offline support
3. **Iteration 3** — Goals module with progress tracking and image storage
4. **Iteration 4** — Journal module with mood tracking and calendar view
5. **Iteration 5** — Analytics screen with fl_chart visualizations
6. **Iteration 6** — AI Insights engine (local, no external API)
7. **Iteration 7** — Bill Reminders with scheduled local notifications
8. **Iteration 8** — Profile settings (name, password, currency, dark mode)
9. **Iteration 9** — Offline sync hardening (pending ops queue, id resolution, SyncManager)
10. **Iteration 10** — Dark mode propagation, currency reactivity, Lottie animations

### 6.2 Tools and Technologies

**Programming Language:**
- Dart 3.x

**Framework:**
- Flutter 3.x (cross-platform mobile — Android & iOS)

**Firebase Services:**
| Service | Usage |
|---|---|
| Firebase Authentication | User registration, login, Google Sign-In, password change |
| Cloud Firestore | Cloud database for all user data with offline persistence enabled |
| Firebase Storage | Declared dependency (profile/goal images stored locally due to offline-first design) |

**Key Packages:**

| Package | Version | Purpose |
|---|---|---|
| `provider` | 6.1.2 | State management (ChangeNotifier pattern) |
| `hive` / `hive_flutter` | 2.2.3 / 1.1.0 | Local offline database |
| `cloud_firestore` | 5.4.4 | Cloud database |
| `firebase_auth` | 5.3.1 | Authentication |
| `google_sign_in` | 6.2.1 | Google OAuth |
| `connectivity_plus` | 6.0.5 | Network state detection |
| `flutter_local_notifications` | 17.2.3 | Local push notifications |
| `android_alarm_manager_plus` | 4.0.3 | Scheduled background alarms for bill reminders |
| `fl_chart` | 0.69.0 | Bar, pie, and line charts |
| `lottie` | 3.1.2 | JSON animation playback |
| `image_picker` | 1.1.2 | Camera/gallery image selection |
| `flutter_image_compress` | 2.3.0 | Image compression before storage |
| `shared_preferences` | 2.3.2 | Lightweight key-value storage (settings, prefs) |
| `table_calendar` | 3.1.2 | Calendar widget for journal screen |
| `uuid` | 4.5.1 | Local UUID generation for offline records |
| `intl` | 0.19.0 | Number and currency formatting |
| `shimmer` | 3.0.0 | Loading skeleton animations |

**Development Tools:**
- Visual Studio Code with Flutter/Dart extensions
- Android Studio (for Android emulator and SDK)
- Firebase Console (database management, security rules, index configuration)
- Git (version control)

### 6.3 Challenges Encountered

**1. Offline-First ID Resolution**

When a bill (or any record) is created offline, it receives a local UUID. When `SyncManager` later syncs it to Firestore, the record gets a new Firestore document ID, and the Hive key is renamed from UUID → Firestore docId. However, the in-memory Provider list still holds the old UUID. If the user subsequently edits the record offline, `isSynced(oldUUID)` returns false (key no longer exists in Hive), causing `SyncManager` to create a new duplicate document instead of updating the existing one.

**Resolution:** Added `findCurrentBillId(searchId, uid, createdAtMs)` which scans Hive by `uid + createdAt` if the direct key lookup fails. This resolves the UUID-to-Firestore-docId rename transparently. The same pattern was adopted consistently for all data types (journals, goals, transactions, bills).

**2. Currency Symbol Not Propagating on Change**

`CurrencyFormatter._symbol` is a static Dart variable. Changing it via `setSymbol()` updates the value in memory but does not trigger any Flutter widget rebuilds. Screens displaying formatted amounts showed the old symbol until the next natural rebuild.

**Resolution:** Created a `CurrencyProvider extends ChangeNotifier`. All screens that display currency-formatted values call `context.watch<CurrencyProvider>()` in their `build()` methods. When the user changes the currency in Profile Settings, `CurrencyProvider.setSymbol()` updates both the static variable and notifies all listeners, causing immediate UI propagation.

**3. Dark Mode Not Applied to Date/Time Pickers**

Material date and time pickers render using the `ColorScheme` provided via a `Theme` override. When `ColorScheme.fromSeed(seedColor: primary)` is used without specifying `brightness`, it always defaults to a light color scheme regardless of the app's current theme mode.

**Resolution:** Added `brightness: Theme.of(ctx).brightness` to all `ColorScheme.fromSeed()` calls inside date/time picker `builder` functions across `add_bill_screen.dart`, `add_goal_screen.dart`, `add_transaction_screen.dart`, and `profile_screen.dart`.

**4. Insights Screen Ignoring Dark Mode**

The `InsightsScreen` was built using hardcoded static colors (`AppTheme.background`, `AppTheme.textDark`, etc.) instead of the dynamic `context.colors` extension, causing it to always render in light mode colors even when dark mode was active.

**Resolution:** Replaced all static `AppTheme` color references with `context.colors.*` using the `AppColorsContext` extension. The `_buildTips()` helper was updated to accept an `AppColors` parameter passed from `build()`.

**5. Bill Reminders Firestore Security Rules and Index**

The initial Firestore security rules did not include a match block for `bill_reminders`, causing all Firestore read/write operations on that collection to be rejected silently. Additionally, the compound query (`where('uid').orderBy('dueDate')`) requires a composite index that must be manually created in the Firebase Console.

**Resolution:** Added the `bill_reminders` collection match block to Firestore security rules with full CRUD validation. Created the composite index for `uid (ASC) + dueDate (ASC)` in the Firebase Console indexes panel.

---

## 7. AI Integration

### 7.1 AI Model / Service Used

MoneyMind uses a **custom, on-device, rule-based AI engine** (`AiSummaryEngine`) written entirely in Dart. No external AI API (such as OpenAI, Google Gemini, or TensorFlow) is used. The engine is located at:

```
lib/core/utils/ai_summary_engine.dart
```

This design choice ensures:
- Zero latency (no network round-trip)
- Full offline functionality
- Zero API costs
- Complete user data privacy (data never leaves the device for AI processing)

### 7.2 Functionality of AI in the System

The AI engine performs **four types of analysis** and outputs two types of results:

| Analysis Module | What It Does |
|---|---|
| Mood Analysis | Examines the last 7 journal entries to identify the dominant mood and generates empathetic, contextualized advice |
| Finance Analysis | Calculates the current month's savings rate (income − expense / income × 100) and categorizes the user's financial health |
| Goal Analysis | Checks goal completion status, progress percentages, and deadline compliance to generate motivational or corrective feedback |
| Behavior Analysis | Identifies the top spending category by amount and detects correlations between negative mood journal entries and spending spikes |

**Outputs:**
1. **Full Summary** (`generateFullSummary`) — A 2–4 sentence natural-language paragraph combining all four analyses, displayed in the gradient header card on the Insights screen
2. **Quick Insights** (`generateQuickInsights`) — A list of 2–4 short metric cards showing savings rate, journal streak, goals nearly complete, and overspending warnings

**Additional function:**
- `analyzeJournalContent(content)` — Scans a journal entry text for keywords across four groups (motivated, stressed, financial, growth) and returns a one-sentence micro-insight displayed immediately after saving a journal entry

### 7.3 Input and Output Process

```
INPUT:
  List<TransactionModel>  ← All transactions for current month
  List<GoalModel>         ← All active and completed goals
  List<JournalModel>      ← All journal entries (sorted newest first)

PROCESSING (on-device, synchronous):
  Step 1: _analyzeMood()
    - Take last 7 journals
    - Count occurrences of each moodLabel
    - Find dominant mood
    - Map to one of 5 text templates

  Step 2: _analyzeFinance()
    - Sum income transactions
    - Sum expense transactions
    - Compute savingsRate = (income - expense) / income × 100
    - Map to one of 4 text templates (≥50%, ≥20%, >0%, negative)

  Step 3: _analyzeGoals()
    - Partition goals into active, completed, overdue, nearlyDone
    - Select highest-priority status and map to text template

  Step 4: _analyzeBehavior()
    - Group expense transactions by category, find top category
    - Calculate its % of total expenses
    - Check if negative-mood journals exceed 50% of total
    - Map to text template if thresholds are met

  Step 5: Join non-empty parts with a space separator

OUTPUT:
  String fullSummary          ← Displayed in Insights header card
  List<Map> quickInsights     ← Displayed as metric grid cards
```

### 7.4 Limitations of AI Component

1. **Rule-based, not learned** — The engine uses handcrafted thresholds and templates, not a trained machine learning model. It cannot improve over time or adapt to individual user patterns.
2. **No NLP** — Journal content analysis uses simple keyword matching, not natural language understanding. Sarcasm, context, and nuance are not detected.
3. **Monthly scope only** — Finance analysis is limited to the current calendar month. Long-term trends are not considered.
4. **No personalization memory** — The engine has no memory of past outputs. It generates insights fresh each time from the current data snapshot.
5. **Limited languages** — All generated text is in English only.

---

## 8. Firebase and Cloud Implementation

### 8.1 Firebase Services Used

| Service | How It Is Used |
|---|---|
| **Firebase Authentication** | Email/password registration and login; Google Sign-In via GoogleSignIn package; password re-authentication before password change; `authStateChanges` stream for session persistence |
| **Cloud Firestore** | Primary cloud database; offline persistence enabled (`persistenceEnabled: true`, `CACHE_SIZE_UNLIMITED`); collections: `users`, `transactions`, `goals`, `journals`, `bill_reminders` |
| **Firebase Storage** | Package declared; local image storage used in current version for offline-first design |

**Firestore Offline Persistence:**
```dart
FirebaseFirestore.instance.settings = const Settings(
  persistenceEnabled: true,
  cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
);
```
This means Firestore itself also caches cloud data locally, serving as a secondary read cache on top of Hive.

### 8.2 Deployment Process

1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com)
2. Register the Android app (`com.yourcompany.moneymind`) and download `google-services.json` to `android/app/`
3. Register the iOS app and download `GoogleService-Info.plist` to `ios/Runner/`
4. Run `flutterfire configure` to generate `lib/firebase_options.dart`
5. Enable **Email/Password** and **Google** sign-in methods in Firebase Console → Authentication
6. Create Firestore database in **production mode**
7. Apply security rules (see Section 8.3)
8. Create composite indexes:
   - Collection: `bill_reminders` | Fields: `uid ASC`, `dueDate ASC`
   - Collection: `transactions` | Fields: `uid ASC`, `createdAt DESC` *(if queried)*
9. Build APK: `flutter build apk --release`
10. Build iOS: `flutter build ios --release` (requires macOS with Xcode)

### 8.3 Security Rules

```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {

    // Users — only the owner can read/write their own document
    match /users/{uid} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }

    // Transactions — uid field must match authenticated user
    match /transactions/{docId} {
      allow read, write: if request.auth != null
        && (resource == null || resource.data.uid == request.auth.uid)
        && (request.resource == null || request.resource.data.uid == request.auth.uid);
    }

    // Goals
    match /goals/{docId} {
      allow read, write: if request.auth != null
        && (resource == null || resource.data.uid == request.auth.uid)
        && (request.resource == null || request.resource.data.uid == request.auth.uid);
    }

    // Journals
    match /journals/{docId} {
      allow read, write: if request.auth != null
        && (resource == null || resource.data.uid == request.auth.uid)
        && (request.resource == null || request.resource.data.uid == request.auth.uid);
    }

    // Bill Reminders
    match /bill_reminders/{docId} {
      allow read, write: if request.auth != null
        && (resource == null || resource.data.uid == request.auth.uid)
        && (request.resource == null || request.resource.data.uid == request.auth.uid);
    }
  }
}
```

### 8.4 Performance Considerations

| Strategy | Implementation |
|---|---|
| **Offline-first reads** | All reads come from Hive first; Firestore is only queried on fresh app starts and after sync |
| **Firestore offline cache** | `persistenceEnabled: true` means Firestore serves reads from cache when offline |
| **Lazy sync** | `SyncManager` only triggers when connectivity is restored, not on every write |
| **Pending ops batching** | Offline edits/deletes are queued in Hive and applied in a single `_syncPendingOps()` pass |
| **Image compression** | `flutter_image_compress` reduces image file size before saving locally, keeping storage footprint small |
| **Compact currency display** | `CurrencyFormatter.formatCompact()` renders large amounts as `₱1.2M` or `₱4.5K` to avoid layout overflow |
| **Shimmer loading skeletons** | Shimmer placeholders are shown while data loads, preventing layout shifts |
| **Single `context.watch`** | Currency rebuilds are efficient — only screens that explicitly `watch<CurrencyProvider>()` rebuild on currency change |

---

## 9. Appendices

### Appendix A — Project File Structure

```
lib/
├── core/
│   ├── constants/      app_constants.dart
│   ├── theme/          app_theme.dart, app_colors.dart
│   └── utils/          ai_summary_engine.dart, currency_formatter.dart,
│                       date_formatter.dart
├── models/             user_model.dart, transaction_model.dart,
│                       goal_model.dart, journal_model.dart, bill_model.dart
├── providers/          auth_provider.dart, transaction_provider.dart,
│                       goal_provider.dart, journal_provider.dart,
│                       bill_provider.dart, theme_provider.dart,
│                       currency_provider.dart
├── screens/
│   ├── auth/           login_screen.dart, register_screen.dart
│   ├── dashboard/      dashboard_screen.dart
│   ├── finance/        finance_screen.dart, add_transaction_screen.dart
│   ├── goals/          goals_screen.dart, add_goal_screen.dart,
│   │                   goal_detail_screen.dart
│   ├── journal/        journal_screen.dart, add_journal_screen.dart,
│   │                   journal_detail_screen.dart
│   ├── bills/          bills_screen.dart, add_bill_screen.dart
│   ├── analytics/      analytics_screen.dart
│   ├── insights/       insights_screen.dart
│   └── profile/        profile_screen.dart
├── services/           auth_service.dart, firestore_service.dart,
│                       local_database_service.dart, sync_manager.dart,
│                       connectivity_service.dart, notification_service.dart,
│                       notification_callbacks.dart, storage_service.dart,
│                       upload_queue_manager.dart
├── widgets/
│   ├── cards/          balance_card.dart, goal_card.dart,
│   │                   transaction_card.dart, bill_card.dart
│   └── common/         lottie_animation.dart, loading_widget.dart,
│                       custom_button.dart
└── main.dart
```

### Appendix B — Supported Transaction Categories

**Income:** Salary, Freelance, Investment, Gift, Other

**Expense:** Food, Transport, Shopping, Entertainment, Healthcare, Education, Utilities, Rent, Personal Care, Other

### Appendix C — Supported Bill Categories

Electricity, Water, Internet, Rent, Insurance, Phone, Subscriptions, Loans, Groceries, Transport, Other

### Appendix D — Supported Currencies

| Symbol | Code | Name |
|---|---|---|
| ₱ | PHP | Philippine Peso |
| $ | USD | US Dollar |
| € | EUR | Euro |
| £ | GBP | British Pound |
| ¥ | JPY | Japanese Yen |
| CA$ | CAD | Canadian Dollar |
| A$ | AUD | Australian Dollar |
| S$ | SGD | Singapore Dollar |
| RM | MYR | Malaysian Ringgit |

### Appendix E — Screenshots / Pictures

*(Attach screenshots of the running application here — dashboard, finance screen, goals, journal, bills, insights, profile settings, dark mode)*

---

*Document generated for MoneyMind v1.0.0 — Flutter & Firebase Mobile Application*
