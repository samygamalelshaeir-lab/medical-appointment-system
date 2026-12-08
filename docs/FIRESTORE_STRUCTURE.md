# Firestore Structure – P10 Medical Appointment System

The database has four collections. Document IDs are the Firebase
Authentication user ID (`uid`) for `users` and `doctors`, and Firestore
auto-generated IDs for `availability_slots` and `appointments`.

## 1. `users/{uid}` – account profile (one per registered user)

| Field | Type | Notes |
|---|---|---|
| `name` | string | Full name from registration |
| `email` | string | Login email |
| `phone` | string | Contact phone |
| `role` | string | `patient` or `doctor` |
| `createdAt` | timestamp | Server timestamp at registration |

Example:

```json
{
  "name": "Nabil Ahmed",
  "email": "nabil@example.com",
  "phone": "01000000000",
  "role": "patient",
  "createdAt": "<server timestamp>"
}
```

## 2. `doctors/{uid}` – public doctor profile (doctors only)

Created automatically when a user registers with the Doctor role; the
document ID equals the doctor's `users` document ID.

| Field | Type | Notes |
|---|---|---|
| `name` | string | Doctor name |
| `email` | string | Contact email |
| `phone` | string | Contact phone |
| `specialty` | string | One of the specialties list (Cardiology, Pediatrics, …) |
| `bio` | string | Short biography |
| `clinicName` | string | Clinic name |
| `clinicAddress` | string | Clinic address |
| `consultationFee` | number | Fee in EGP |
| `rating` | number | Display rating (0 until rated) |
| `isAvailable` | boolean | Whether the doctor accepts bookings |
| `updatedAt` | timestamp | Last profile update |

## 3. `availability_slots/{slotId}` – bookable time slots

| Field | Type | Notes |
|---|---|---|
| `doctorId` | string | Owner doctor's `uid` |
| `startTime` | timestamp | Slot start |
| `endTime` | timestamp | Slot end |
| `status` | string | `available` or `booked` |
| `bookedBy` | string \| null | Patient `uid` when booked |
| `appointmentId` | string \| null | Linked appointment when booked |
| `isOnline` | bool | `true` when the slot is an online consultation instead of a clinic visit |
| `createdAt` | timestamp | Creation time |

## 4. `appointments/{appointmentId}` – bookings

| Field | Type | Notes |
|---|---|---|
| `patientId` | string | Booking patient's `uid` |
| `patientName` | string | Patient name (denormalized for display) |
| `doctorId` | string | Doctor's `uid` |
| `doctorName` | string | Doctor name (denormalized for display) |
| `specialty` | string | Doctor specialty at booking time |
| `slotId` | string | Linked `availability_slots` document ID |
| `dateTime` | timestamp | Appointment start |
| `endTime` | timestamp | Appointment end |
| `reason` | string | Reason for the visit |
| `status` | string | `upcoming`, `completed`, or `cancelled` |
| `approval` | string | `pending`, `accepted`, or `rejected` – the doctor's decision on a new booking |
| `isOnline` | bool | `true` for an online consultation |
| `meetingUrl` | string | Video call link, set for online consultations |
| `paymentMethod` | string | `vodafone_cash` or `cash_at_clinic`, recorded only – no money is collected in the app |
| `paymentStatus` | string | `demo` in this build |
| `feeReceived` | bool | The doctor marks the consultation fee as received for online consultations |
| `createdAt` | timestamp | Booking time |

Example:

```json
{
  "patientId": "patient-uid",
  "patientName": "Nabil Ahmed",
  "doctorId": "doctor-uid",
  "doctorName": "Dr. Sara Adel",
  "specialty": "Cardiology",
  "slotId": "slot-doc-id",
  "dateTime": "<timestamp>",
  "endTime": "<timestamp>",
  "reason": "Chest pain checkup",
  "status": "upcoming",
  "approval": "pending",
  "isOnline": false,
  "meetingUrl": "",
  "paymentMethod": "vodafone_cash",
  "paymentStatus": "demo",
  "feeReceived": false,
  "createdAt": "<server timestamp>"
}
```

## Relationships

- `users/{uid}` and `doctors/{uid}` share the same ID for doctor accounts.
- A slot belongs to one doctor (`doctorId`) and, once booked, to one
  appointment (`appointmentId`) and one patient (`bookedBy`).
- An appointment links one patient, one doctor, and one slot; the slot is
  freed (status back to `available`) when the appointment is cancelled or
  rescheduled, inside the same Firestore transaction.

## Indexes

Composite indexes are declared in `firestore.indexes.json`:

- `availability_slots`: `doctorId` ASC + `startTime` ASC
- `appointments`: `patientId` ASC + `dateTime` DESC
- `appointments`: `doctorId` ASC + `dateTime` DESC

## Security rules summary

`firestore.rules` enforces: users read/edit only their own profile; only the
owning doctor writes a doctor profile or slots; a patient may book only an
`available` slot for themselves or free their own booked slot; appointments
are readable only by their patient and doctor. The database is never left in
open test mode.
