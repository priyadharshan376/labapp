# LabApp — Flutter Mobile Client

Mobile application built with **Flutter** and **Dart** for laboratory workflow management, patient records, test tracking, and PDF report generation.

> **Note:** The Flutter project is currently nested inside `lab_app/lab_app/`. Moving it to the repository root is a planned cleanup step.

## Features

- Role-based authentication (`auth_service.dart`)
- Patient management (`patient_service.dart`)
- Test results & PDF report generation (`result_service.dart`, `pdf_service.dart`)
- Firebase Firestore integration (`firestore_service.dart`)

## Folder Structure

```text
lab_app/lab_app/
├── lib/
│   ├── main.dart
│   └── core/
│       ├── constants/
│       ├── models/
│       ├── router/
│       ├── services/
│       ├── theme/
│       └── widgets/
├── assets/
└── pubspec.yaml
```

## Running Locally

```bash
cd lab_app/lab_app
flutter pub get
flutter run
```

## License

MIT — see [LICENSE](LICENSE).
