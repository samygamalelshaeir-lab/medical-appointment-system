# System Documentation – P10 Medical Appointment System

## 1. Problem statement

Patients often need a simple way to discover doctors, compare specialties and consultation fees, see real availability, and reserve an appointment without phone calls or conflicting bookings. Doctors need a workspace to publish clinic availability and manage booked patients.

The Medical Appointment System solves this with a Flutter mobile application backed by Firebase Authentication and Cloud Firestore. Patients browse doctors and book available slots. Doctors maintain profiles, publish slots, and manage appointment statuses. Firestore transactions prevent two patients from booking the same slot.

## 2. Target users

### Patient

- Wants to find a suitable doctor quickly.
- Needs clear specialty, clinic, fee, and availability information.
- Books, reschedules, and cancels appointments.
- Supplies a reason for the visit.

### Doctor

- Maintains a professional profile and specialty.
- Publishes and removes available appointment slots.
- Reviews booked patients and visit reasons.
- Confirms, completes, or cancels appointments.

## 3. Functional requirements

| ID | Requirement | Implementation |
|---|---|---|
| FR1 | Users register and log in securely. | Firebase Authentication with validated forms. |
| FR2 | Registration captures Patient or Doctor role. | Role selector in `RegisterScreen`; role stored in `users/{uid}`. |
| FR3 | Unauthenticated users cannot open protected screens. | `AuthGate` routes by authentication and profile state. |
| FR4 | Doctors manage professional profiles. | Profile screen updates `doctors/{uid}` and linked user fields. |
| FR5 | Patients browse and filter doctors. | Home and Doctors List search/filter by text, specialty, and availability. |
| FR6 | Doctors publish availability. | Doctor Dashboard creates future, non-overlapping slots. |
| FR7 | Patients view open slots. | Doctor Details streams available future slots. |
| FR8 | Patients book appointments. | Booking screen collects the visit reason and confirms the booking. |
| FR9 | Double booking is prevented. | Booking, cancellation, and rescheduling use Firestore transactions. |
| FR10 | Patients manage appointments. | My Appointments supports upcoming/past/cancelled views, cancellation, and rescheduling. |
| FR11 | Doctors manage appointments. | Dashboard and appointments views support confirm, complete, and cancel actions. |
| FR12 | Destructive actions require confirmation. | Dialogs guard appointment cancellation, slot deletion, and logout. |
| FR13 | Data persists across restarts. | All domain data is stored in Cloud Firestore. |
| FR14 | Errors and loading states are visible. | Shared loading, empty, and error widgets plus user-friendly snackbars. |
| FR15 | A new booking waits for the doctor's decision. | Appointments carry `approval` (`pending`, `accepted`, `rejected`); the doctor accepts or rejects from the dashboard, the patient sees the decision, and a rejected booking frees its slot. |
| FR16 | Patients choose how they will pay, without paying in the app. | Payment screen after the booking form records `vodafone_cash` or `cash_at_clinic` and states that nothing is charged in this build. |
| FR17 | Online consultations are supported. | A doctor can mark a slot as an online consultation; the appointment carries a Jitsi Meet link and the doctor can confirm the fee was received. |
| FR18 | The interface works in Arabic and English. | Flutter localisation (`lib/l10n/`) with full RTL, switchable from any screen and remembered per device. |
| FR19 | The web build installs on a phone. | PWA manifest, icons, service worker and standalone display in `web/`. |

## 4. Data entities and operations

| Entity | Create | Read | Update | Delete |
|---|---|---|---|---|
| User profile | Registration | Auth gate/profile | Profile screen | Not supported |
| Doctor profile | Doctor registration | Home/list/details | Profile screen | Not supported |
| Availability slot | Doctor dashboard | Details/dashboard | Booking/cancellation transactions | Doctor dashboard when available |
| Appointment | Booking transaction | Patient/doctor appointment lists | Confirm/complete/cancel/reschedule | Patient/doctor deletes a cancelled record (active ones are cancelled first) |

## 5. Use-case diagram

```mermaid
flowchart LR
    Patient((Patient))
    Doctor((Doctor))
    Auth[Firebase Authentication]
    DB[(Cloud Firestore)]

    Patient --> Register[Register / Login]
    Doctor --> Register
    Register --> Auth

    Patient --> Browse[Browse and filter doctors]
    Patient --> Book[Book available slot]
    Patient --> ManageOwn[Reschedule or cancel own appointment]
    Patient --> EditPatient[Edit patient profile]

    Doctor --> EditDoctor[Edit doctor profile]
    Doctor --> Publish[Publish or delete slots]
    Doctor --> Review[Review booked patients]
    Doctor --> UpdateStatus[Confirm, complete, or cancel appointments]

    Browse --> DB
    Book --> DB
    ManageOwn --> DB
    EditPatient --> DB
    EditDoctor --> DB
    Publish --> DB
    Review --> DB
    UpdateStatus --> DB
```

## 6. Screen navigation diagram

```mermaid
flowchart TD
    Start[App start] --> AuthGate{Authenticated?}
    AuthGate -->|No| Login[Login Screen]
    Login --> Register[Registration Screen]
    Register --> AuthGate
    Login --> AuthGate

    AuthGate -->|Patient| PatientShell[Patient shell]
    PatientShell --> Home[Home Screen]
    PatientShell --> Doctors[Doctors List Screen]
    PatientShell --> PatientAppointments[My Appointments Screen]
    PatientShell --> PatientProfile[Profile Screen]

    Home --> Doctors
    Home --> Details[Doctor Details Screen]
    Doctors --> Details
    Details --> Booking[Booking Screen]
    Booking --> PatientAppointments

    AuthGate -->|Doctor| DoctorShell[Doctor shell]
    DoctorShell --> Dashboard[Doctor Dashboard Screen]
    DoctorShell --> DoctorAppointments[My Appointments Screen]
    DoctorShell --> DoctorProfile[Profile Screen]
```

## 7. Security design

- Firebase Authentication verifies identity.
- The application checks the signed-in user's Firestore role before showing role-specific navigation.
- Firestore Security Rules restrict writes to document owners and permitted role transitions.
- Appointment reads are limited to the appointment's patient and doctor.
- Patient slot updates are limited to booking an available slot for themselves or freeing their own booked slot during cancellation.
- Open test-mode rules are not used.

## 8. Reliability and error handling

- Forms validate email, password, phone, required fields, and numeric fees before submission.
- Firebase Auth errors are mapped to user-friendly messages.
- Firestore streams expose loading, empty, and error states.
- Slot creation rejects past slots, invalid time ranges, and overlaps.
- Booking and rescheduling re-check slot availability inside transactions.
- Cancellation frees the linked slot only when it still belongs to that appointment.
