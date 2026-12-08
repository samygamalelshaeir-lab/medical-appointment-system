# Medical Appointment System

A Flutter app that connects patients with doctors. Patients search for a doctor by specialty, see real availability and book a slot with a reason for the visit. Doctors keep a public profile, publish the time slots they are free for, and manage the appointments booked with them. Booking, cancelling and rescheduling run inside Firestore transactions, so the same slot cannot be booked twice.

**Live demo:** https://medical-appointment-demo-19795.web.app

The demo runs this same app against a separate Firebase project, so the Firebase configuration committed here is not the one the demo uses. This repository is the app's source; it is not a byte-for-byte copy of the deployed build.

Checked end to end on the live demo on 8 December 2026: the doctor list, a doctor profile with its open slots, and a completed booking all work.

## What it does

- Email and password authentication: register, log in, log out, reset a forgotten password.
- Two roles, chosen at registration: **patient** and **doctor**.
- A patient browses doctors, filters by specialty or by "available only", opens a profile, picks a free slot and books it with a reason for the visit. Booked appointments can be cancelled or moved to another slot.
- A doctor edits a public profile (specialty, biography, clinic, address, fee), publishes and deletes availability slots, and confirms, completes or cancels the appointments patients booked.
- Protected screens: signed-out users never reach the app shell.
- Loading, empty and error states on every screen that reads from Firestore, and a confirmation dialog before anything destructive.

## Screens

| # | Screen | File |
|---|---|---|
| 1 | Login | `lib/screens/login_screen.dart` |
| 2 | Registration | `lib/screens/register_screen.dart` |
| 3 | Home | `lib/screens/home_screen.dart` |
| 4 | Doctors list | `lib/screens/doctors_list_screen.dart` |
| 5 | Doctor details | `lib/screens/doctor_details_screen.dart` |
| 6 | Booking | `lib/screens/booking_screen.dart` |
| 7 | My appointments | `lib/screens/my_appointments_screen.dart` |
| 8 | Doctor dashboard | `lib/screens/doctor_dashboard_screen.dart` |
| 9 | Profile | `lib/screens/profile_screen.dart` |

`AuthGate` decides between the login screen and the app shell, and `MainShell` gives each role its own bottom navigation.

## Stack

- **Flutter / Dart** (Dart SDK 3.6 or newer) for the app itself.
- **Firebase Authentication** with email and password.
- **Cloud Firestore** as the only data store, with security rules and composite indexes in this repository.
- **Firebase Hosting** for the web build that runs as the demo.
- `intl` for date and time formatting, `flutter_lints` for the linter.

## Running it

This repository holds the Dart source, the Firestore rules and indexes, the tests and the documentation. The platform folders (`android/`, `ios/`, `web/`) are not committed; generate them once:

```bash
flutter create .
flutter pub get
```

Then point the app at a Firebase project of your own:

```bash
dart pub global activate flutterfire_cli
flutterfire configure
```

`flutterfire configure` rewrites `lib/firebase_options.dart` for your project and writes the platform Firebase files (`android/app/google-services.json`, `ios/Runner/GoogleService-Info.plist`). In the Firebase console, enable **Authentication → Email/Password** and create a **Cloud Firestore** database.

Deploy the rules and indexes that are in this repository:

```bash
firebase deploy --only firestore:rules,firestore:indexes
```

Run it on a device or emulator:

```bash
flutter run
```

Or build the web version that the demo serves:

```bash
flutter build web
firebase deploy --only hosting
```

### Trying the whole flow

1. Register a **doctor**, open Profile and fill in specialty, biography, clinic, address and fee.
2. In the Doctor dashboard, add a few future slots.
3. Log out, register a **patient**, open Doctors, filter by specialty, open the doctor and book a slot.
4. Open My appointments to reschedule or cancel it.
5. Log back in as the doctor to confirm and complete the appointment.

## Configuration

`lib/firebase_options.dart` in this repository is configured for the Firebase project `lab1-2261`, the project this app was built on. The public demo is deployed against a different project, so if you are running this locally, either regenerate the file with `flutterfire configure` or replace its values with your own project's web and Android configuration. Nothing else in the code needs to change.

Only the public client configuration is committed. No service account key, no admin credentials and no server secret is in this repository, and none should be added.

## Data model

Four Firestore collections: `users`, `doctors`, `availability_slots` and `appointments`. Field-by-field tables and example documents are in [`docs/FIRESTORE_STRUCTURE.md`](docs/FIRESTORE_STRUCTURE.md).

The composite indexes the app's queries need are in `firestore.indexes.json`:

- `availability_slots`: `doctorId` ascending, `startTime` ascending
- `appointments`: `patientId` ascending, `dateTime` descending
- `appointments`: `doctorId` ascending, `dateTime` descending

## Double-booking prevention

`FirestoreService.bookAppointment` runs in a transaction: it re-reads the chosen slot, checks that it still exists and is still `available`, writes the appointment, and marks the slot `booked` with the patient and the appointment linked to it. Two patients tapping the same slot at the same moment cannot both succeed. Cancelling and rescheduling use the same transaction pattern, so the appointment and its slot always move together.

## Tests

```bash
flutter test
```

The tests cover the model serialisation and the form validators.

## Documentation

- [`docs/SYSTEM_DOCUMENTATION.md`](docs/SYSTEM_DOCUMENTATION.md) - problem statement, personas, requirements, use-case and navigation diagrams.
- [`docs/FIRESTORE_STRUCTURE.md`](docs/FIRESTORE_STRUCTURE.md) - collections, fields, sample documents, indexes.
- [`docs/DEMO_SCRIPT.md`](docs/DEMO_SCRIPT.md) - step-by-step walkthrough of every feature.
- [`SPEC_CHECKLIST.md`](SPEC_CHECKLIST.md) - each project requirement mapped to the code that implements it.
- [`FINAL_REPORT.md`](FINAL_REPORT.md) - the project report.

## What the demo adds on top of the course build

- **Payment step.** After choosing a slot the patient picks how to pay: Vodafone Cash
  (fee sent from the phone before the visit) or cash at the clinic. The build records
  the method only and charges nothing; the screen says so. The doctor can mark the
  fee as received for online consultations.
- **Doctor approval.** A new booking arrives as `approval: pending`. The doctor accepts
  or rejects it from the dashboard; the patient sees pending / accepted / rejected and
  can pick a new slot if rejected. Rejecting frees the slot.
- **Online consultations.** A slot can be marked online. The patient joins a video call
  from the browser (Jitsi Meet link generated per appointment); the fee is settled
  between patient and doctor by Vodafone Cash, outside the app.
- **Arabic and English** with full RTL, switchable from any screen.
- **Installable PWA** (manifest, icons, service worker, standalone display), so it can
  be added to the home screen on Android and iPhone.

Live demo: https://medical-appointment-demo-19795.web.app
