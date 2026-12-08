# Specification Checklist – P10 Medical Appointment System

Checked against: the project catalog entry for the Medical Appointment System
(description, suggested screens, mandatory project-specific features, common
technical requirements) and the official *System Analysis & Design – Project*
document (sections 5.1–5.6 and the deliverables list).

## Project-specific requirements

| Requirement | Status | Where it is implemented |
|---|---|---|
| An appointment booking application that connects patients with doctors and manages available appointment times | Done | Whole app; `lib/screens/`, `lib/services/firestore_service.dart` |
| 8–10 screens: Login, Registration, Home, Profile, Doctors, Doctor Details, Booking, My Appointments, Doctor Dashboard | Done (10 screens, adding Payment) | `login_screen.dart`, `register_screen.dart`, `home_screen.dart`, `profile_screen.dart`, `doctors_list_screen.dart`, `doctor_details_screen.dart`, `booking_screen.dart`, `payment_screen.dart`, `my_appointments_screen.dart`, `doctor_dashboard_screen.dart` |
| Requirement 1: Manage doctor profiles and specialties | Done | Doctor registration creates `doctors/{uid}`; Profile screen edits name, phone, specialty, bio, clinic, address, fee; `FirestoreService.updateDoctorProfile` |
| Requirement 2: Display available appointment slots | Done | Doctor Details streams future `available` slots; `FirestoreService.slotsForDoctor` |
| Requirement 3: Book and cancel appointments | Done | Booking screen + `bookAppointment`; My Appointments cancel + `cancelAppointment` (also reschedule, confirm, complete) |
| Requirement 4: Prevent double-booking | Done | Booking re-reads the slot inside a Firestore transaction and rejects it unless it is still `available` and in the future; cancel/reschedule use the same transaction pattern |
| Requirement 5: Provide patient and doctor roles | Done | Role chosen at registration, stored in `users/{uid}.role`; `AuthGate`/`MainShell` route each role to its own screens; Firestore rules enforce the roles |

## Common technical requirements

| Requirement | Status | Where |
|---|---|---|
| 1. Flutter and Dart using Android Studio | Done | Flutter project; open the folder in Android Studio (see `README.md` setup) |
| 2. Firebase Authentication: registration, login, logout, password reset | Done | `lib/services/auth_service.dart`; reset flow on the Login screen |
| 3. Cloud Firestore database integration | Done | `lib/services/firestore_service.dart`; collections documented in `docs/FIRESTORE_STRUCTURE.md` |
| 4. Create, Read, Update, Delete operations | Done | Create: register, add slot, book. Read: doctor/slot/appointment streams. Update: profile edit, reschedule, confirm/complete/cancel. Delete: doctor deletes an available slot (`deleteSlot`); patient/doctor deletes a cancelled appointment (`deleteAppointment`, confirmation dialog, allowed by `firestore.rules` only for cancelled records) |
| 5. At least five functional application screens | Done (9) | See screen list above |
| 6. Input validation, navigation, error handling | Done | `lib/utils/validators.dart`, form validation on every form, `Navigator`/`MaterialPageRoute` navigation, loading/empty/error widgets in `lib/widgets/state_widgets.dart`, friendly auth error messages |
| 7. Appropriate Firestore security rules | Done | `firestore.rules` (role- and owner-based; no open test mode) |
| 8. Use-case diagram, navigation diagram, project documentation | Done | `docs/diagrams/use_case_diagram.svg`, `docs/diagrams/navigation_diagram.svg`, `docs/SYSTEM_DOCUMENTATION.md`, `FINAL_REPORT.md` |
| 9. All requirements in the official project document | Done in code; see below | Sections 5.1–5.6 mapped below |

## Official document sections 5.1–5.6

| Section | Status | Evidence |
|---|---|---|
| 5.1 Analysis and planning | Done | `docs/SYSTEM_DOCUMENTATION.md` sections 1–6; diagrams in `docs/diagrams/` |
| 5.2 User interface and screens | Done | 9 screens with working navigation, consistent theme (`lib/utils/app_theme.dart`), empty/loading feedback |
| 5.3 User authentication | Done | Registration/login/logout/password reset; `AuthGate` blocks protected screens when signed out; wrong-credential errors are shown |
| 5.4 Firestore database design | Done | `docs/FIRESTORE_STRUCTURE.md` (collections, fields, types, relationships, sample documents) |
| 5.5 CRUD functionality | Done | See requirement 4 above; destructive actions (cancel, delete slot, logout) ask for confirmation |
| 5.6 Integration and error handling | Done | Loading indicators, empty states, auth/Firestore error messages; data persists in Firestore across restarts |

## Deliverables (official document section 7)

| Deliverable | Status |
|---|---|
| 1. Project description, target users, functional requirements | Done – `FINAL_REPORT.md`, `docs/SYSTEM_DOCUMENTATION.md` |
| 2. Use-case diagram and navigation diagram | Done – `docs/diagrams/` |
| 3. Screenshots of the implemented screens | **To capture after the first run** – checklist in `FINAL_REPORT.md` section 8 |
| 4. Complete Flutter/Dart source code and Firebase configuration | Done – this package; `lib/firebase_options.dart` is the team's configuration for project `lab1-2261` |
| 5. Documented Firestore structure | Done – `docs/FIRESTORE_STRUCTURE.md` |
| 6. Working authentication and CRUD demonstrations | Code done; **demonstrate live** with `docs/DEMO_SCRIPT.md` |
| 7. APK or a demonstrated run on an emulator/device | **To produce locally** – `flutter run` or `flutter build apk` after setup |
| 8. Final report and live presentation/demo | Report done except team names/IDs, submission date, and screenshots; demo script in `docs/DEMO_SCRIPT.md` |

## Data supplied by the team and how it was used

- `firebase_options.dart` (project `lab1-2261`) is included unchanged as
  `lib/firebase_options.dart`.
- The team's login/registration/home lab screens (`Login.dart`,
  `Registeration.dart`, `Homepage.dart`, `SLogin.dart`, `SRegister.dart`,
  `SHomepage.dart`) were the basis for the authentication flow: validated
  email/password forms, loading state, error messages, and logout. The final
  screens keep that structure and add the project requirements the labs did
  not cover (name, phone, Patient/Doctor role, specialty, password reset,
  role-based routing, Firestore profile documents). The lab files' incorrect
  `material_ui`/`cupertino_ui` imports were replaced with
  `package:flutter/material.dart`.
- The lab exercises (widgets, `setState`, forms, lists, navigation) cover the
  prerequisite skills in section 4 of the official document; they are not
  part of the submitted app code.
- The Firebase setup notes (`flutter firebase configuration.txt`) are
  reflected in the `README.md` setup guide (`flutterfire configure` step).

## Verification status

- The Dart code was statically reviewed (imports, transaction read-before-write
  order, role checks in rules, screen coverage). Model/validator unit tests
  are included in `test/models_test.dart`.
- The app was **not** compile-tested in the packaging environment because no
  Flutter SDK is installed there. Run `flutter pub get`, `flutter test`, and
  `flutter run` locally as the first setup step; if a step fails, note the
  exact error text.


## Review update

- Added `lib/utils/error_messages.dart` (`friendlyError`) so Firestore, Auth
  and network failures show understandable messages on every screen.
- Registration now rolls back the Auth account if the Firestore profile write
  fails (no orphan accounts).
- Added a true Delete for the Appointment entity (cancelled records only).
- `pubspec.yaml` SDK constraint raised to Dart 3.6 (needed for `CardThemeData`).
- Still not compile-tested here (no Flutter SDK in the build environment);
  run `flutter pub get && flutter test && flutter run` first.
- Section 9 of `FINAL_REPORT.md` holds the mandatory AI-use declaration.

## Extended feature set (added after the brief)

These go beyond the course brief and are in the same build:

| Feature | Where it lives |
|---|---|
| Payment step: Vodafone Cash or cash at the clinic, recorded only, nothing charged | `lib/screens/payment_screen.dart`; `paymentMethod`, `paymentStatus` and `feeReceived` on `appointments` |
| Doctor approval of a booking (pending / accepted / rejected), with the slot freed on rejection | `approval` on `appointments`; `FirestoreService.setApproval`; doctor Appointments screen |
| Arabic and English with full right-to-left layout | `lib/l10n/app_en.arb`, `lib/l10n/app_ar.arb`, `AppLocale`, `LanguageToggle` |
| Online consultations: online slot, browser video call, fee confirmed by the doctor | `isOnline` on slots and appointments, `meetingUrl`, `lib/utils/meeting_link.dart`, `JoinCallButton` |
| Installable PWA for phones | `web/manifest.json`, `web/index.html`, service worker, `web/icons/` |
