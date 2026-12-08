# Final Report – P10 Medical Appointment System

**Course:** System Analysis & Design
**Team members:** [Name 1 – Student ID], [Name 2 – Student ID]
**Submission date:** [DD/MM/YYYY]

> Before submitting: fill in the team names, student IDs, and submission
> date above, and add the screenshots listed in section 8.

## 1. Project description

The Medical Appointment System is an appointment booking application that
connects patients with doctors and manages available appointment times.
Patients browse doctors by specialty, view real availability, and book,
reschedule, or cancel appointments. Doctors maintain their professional
profiles, publish available time slots, and manage booked appointments.
Firestore transactions guarantee that the same slot can never be booked by
two patients.

## 2. Target users

- **Patient:** finds a suitable doctor, checks specialty, clinic, fee, and
  availability, and books an appointment with a visit reason.
- **Doctor:** maintains a profile and specialty, publishes availability, and
  confirms, completes, or cancels appointments.

## 3. Functional requirements

1. Manage doctor profiles and specialties.
2. Display available appointment slots.
3. Book and cancel appointments.
4. Prevent double-booking.
5. Provide patient and doctor roles.
6. Record how the patient will pay, without collecting money in the app.
7. Let the doctor accept or reject a booking, and show the decision to the
   patient.
8. Offer online consultations with a video link.
9. Work in Arabic and English with right-to-left layout.
10. Install on a phone home screen as a PWA.

Supporting requirements: Firebase Authentication (registration, login,
logout, password reset), Cloud Firestore integration, full CRUD operations,
at least five functional screens (the app has ten), input validation,
navigation, error handling, and Firestore security rules. The requirement-by-
requirement mapping is in `SPEC_CHECKLIST.md`.

## 4. System design

- **Use-case diagram:** `docs/diagrams/use_case_diagram.svg`
- **Navigation diagram:** `docs/diagrams/navigation_diagram.svg`
- **Screens (10):** Login, Registration, Home, Profile, Doctors, Doctor
  Details, Booking, Payment, My Appointments, Doctor Dashboard.
- **Architecture:** Flutter/Dart UI organized into screens, widgets, models,
  services, and utilities. `AuthService` wraps Firebase Authentication;
  `FirestoreService` owns all Firestore reads/writes, including the booking,
  cancellation, and rescheduling transactions.

## 5. Database design

Four Firestore collections: `users`, `doctors`, `availability_slots`, and
`appointments`. Field names, types, relationships, sample documents, indexes,
and the security-rules summary are documented in
`docs/FIRESTORE_STRUCTURE.md`.

## 6. CRUD operations

| Operation | Where it is demonstrated |
|---|---|
| Create | Register an account; doctor adds a time slot; patient books an appointment |
| Read | Doctor list/details, available slots, appointment lists (live Firestore streams) |
| Update | Edit profile; reschedule an appointment; doctor confirms/completes an appointment |
| Delete | Doctor deletes an available time slot; patient or doctor deletes a cancelled appointment record (after a confirmation dialog); cancelling frees the booked slot |

## 7. Double-booking prevention

Booking runs inside a Firestore transaction: the slot is re-read, checked to
still be `available` and in the future, then the appointment is created and
the slot is marked `booked` atomically. If another patient booked the slot
first, the transaction fails with a clear message instead of creating a
second booking. Cancellation and rescheduling use the same pattern, freeing
the old slot only when it still belongs to that appointment.

## 8. Screenshots

Capture these after the first successful run and insert them here:

1. Login screen (including a wrong-password error)
2. Registration screen with the Patient/Doctor role selector
3. Home screen
4. Doctors list with search/filter
5. Doctor Details with available slots
6. Booking screen
7. My Appointments (patient)
8. Doctor Dashboard with slots and booked patients
9. Profile screen

## 9. Testing

- Model and validator unit tests: `test/models_test.dart` (`flutter test`).
- Manual test flow: register a doctor, add slots, register a patient, book,
  try booking the same slot with a second patient (must be rejected),
  reschedule, cancel (slot becomes available again), log in as the doctor and
  confirm/complete the appointment. The full script is in
  `docs/DEMO_SCRIPT.md`.

## 10. Limitations and future work

- Ratings are stored but not yet collected from patients after visits.
- The payment step records the chosen method only; no money moves through the
  app. Online consultation fees are settled between patient and doctor by
  Vodafone Cash and the doctor marks the fee as received.
- Notifying the doctor of a new booking needs an outbound message provider
  (WhatsApp Business Cloud API, or an email sender with a verified domain).
  The app shows the status inside the app; the outbound hook is not connected.
- Doctor availability is created slot by slot; recurring weekly schedules are
  a natural extension.
- The Firebase web configuration is supplied at build time with
  `--dart-define`, so the repository holds no keys. The Android, iOS and
  desktop apps are not registered in the demo Firebase project yet.


## 9. AI-use declaration (mandatory – complete before submitting)

The course policy requires every team to disclose AI assistance, even if none
was used, and to be able to explain, modify, and debug every part of the
submitted work. Fill in the table honestly.

| Declaration item | Team response |
|---|---|
| Did you use any LLM or AI tool? (Yes/No) | |
| If yes, list the tools used. | |
| Did an AI tool generate any code or project content? (Yes/No) | |
| Did the team review, understand, test, and modify AI-generated material? (Yes/No) | |

| No. | LLM / AI tool | How was it used? | Relevant chat history (transcript or link) |
|---|---|---|---|
| 1 | | | |
| 2 | | | |

Screenshots, test results, and demo evidence must come from your own real run
of the app; do not substitute generated or invented material.
