# LabCare — Medical Diagnostic Lab App

A Flutter application for managing a medical diagnostic laboratory — dashboard overview, appointments, patient records, test results, and PDF lab reports.

---

## Features Included
- **Authentication**: Splash screen, email/password login, password reset, and GoRouter auth guard (`firebase_auth`).
- **Dashboard**: Live overview metrics (patients, today's appointments, pending/ready results), today's schedule, pending results list, and quick actions.
- **Appointments**: Interactive weekly/monthly calendar (`table_calendar`), live day-wise appointment list, slot availability checking, status updates, and deletion.
- **Patients**: Live patient directory with instant search, add/edit/delete patient profiles, and linked appointment & test result history.
- **Test Results & PDF Reports**: Dynamic multi-parameter result entry & editing, status filtering (`Pending`, `Processing`, `Ready`), in-app PDF preview (`printing`), and PDF report sharing (`pdf` + `share_plus`).
- **Bundled Assets**: Includes `Poppins` font weights (`Regular`, `Medium`, `SemiBold`, `Bold`) and `assets/images/app_icon.png` for `flutter_launcher_icons`.

---

## Setup Instructions

### Step 1 — Generate platform folders (if not already present)
```bash
flutter create .
```

### Step 2 — Get dependencies
```bash
flutter pub get
```

### Step 3 — Generate app launcher icons (optional)
```bash
dart run flutter_launcher_icons
```

### Step 4 — Firebase setup
1. Create a Firebase project at [console.firebase.google.com](https://console.firebase.google.com).
2. Enable **Email/Password** authentication and **Cloud Firestore**.
3. Run `flutterfire configure` (or add `google-services.json` / `GoogleService-Info.plist`).

### Step 5 — Run & Test
```bash
flutter analyze
flutter test
flutter run
```

---

## Folder Structure

```
lib/
├── main.dart
├── core/
│   ├── constants/
│   │   └── lab_constants.dart
│   ├── models/
│   │   └── models.dart
│   ├── router/
│   │   └── app_router.dart
│   ├── services/
│   │   ├── auth_service.dart
│   │   ├── firestore_service.dart
│   │   ├── patient_service.dart
│   │   ├── pdf_service.dart
│   │   └── result_service.dart
│   ├── theme/
│   │   └── app_theme.dart
│   └── widgets/
│       ├── main_shell.dart
│       └── state_views.dart
└── features/
    ├── appointments/screens/
    │   ├── appointments_screen.dart
    │   └── book_appointment_screen.dart
    ├── auth/screens/
    │   ├── login_screen.dart
    │   └── splash_screen.dart
    ├── dashboard/screens/
    │   └── dashboard_screen.dart
    ├── patients/screens/
    │   ├── add_patient_screen.dart
    │   ├── patient_detail_screen.dart
    │   └── patients_screen.dart
    └── results/screens/
        ├── add_result_screen.dart
        ├── result_detail_screen.dart
        └── results_screen.dart
```
