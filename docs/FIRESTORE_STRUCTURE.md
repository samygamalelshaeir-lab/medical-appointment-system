# Firestore Structure – P10 Medical Appointment System

The database has six collections. Document IDs are the Firebase
Authentication user ID (`uid`) for `users` and `doctors`, and Firestore
auto-generated IDs for `availability_slots`, `appointments`, `waiting_list`
and `notifications`.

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

## 5. `waiting_list/{entryId}` – one patient's place in a doctor's line

| Field | Type | Notes |
|---|---|---|
| `doctorId` | string | The doctor whose line this is |
| `doctorName`, `specialty`, `clinicId` | string | Denormalized for display |
| `patientId`, `patientName`, `patientPhone` | string | Who is standing in line |
| `status` | string | `waiting`, `offered`, `booked`, `declined`, `expired` or `cancelled` |
| `createdAt` | timestamp | When they joined; the line is served in this order |
| `offerSlotId` | string | The freed slot currently offered to them |
| `offerStart`, `offerEnd` | timestamp | The slot's own times, so the offer reads on its own |
| `offeredAt` | timestamp | When the offer was written |
| `offerExpiresAt` | timestamp | When the offer lapses; the slot then goes to the next in line |
| `appointmentId` | string | The booking they made from the offer |

A freed slot is offered to the first entry with status `waiting`. The offer
lasts the shorter of 30 minutes and the time left before the appointment minus
15 minutes, and a slot starting sooner than that is not offered at all. When
the window passes without an answer, the entry becomes `expired` and the slot
moves to the next patient; the same happens when they decline.

## 6. `notifications/{notificationId}` – a message for one patient

| Field | Type | Notes |
|---|---|---|
| `patientId` | string | The only patient who can read it |
| `kind` | string | `slot_offer`, `turn_time` or `waiting_joined` |
| `doctorId`, `doctorName` | string | Who the message is about |
| `slotId`, `waitingEntryId`, `appointmentId` | string | What it refers to |
| `startAt` | timestamp | The slot or the new turn time |
| `expiresAt` | timestamp | For a slot offer, the moment it lapses |
| `position` | number | Place in line or in the day's queue |
| `read` | bool | Set by the patient |
| `createdAt` | timestamp | Server timestamp when written |

Only the facts are stored; the sentence is built in the app in the language
the patient is reading.

## 7. `clinics/{clinicId}` – one branded clinic and its paid month

| Field | Type | Notes |
|---|---|---|
| `name`, `nameAr` | string | Clinic name in English and Arabic |
| `specialty` | string | One of the specialties list |
| `address`, `phone`, `hours` | string | Public contact details |
| `logo` | string | Base64 PNG, kept inside the document |
| `services` | array | `{name, nameAr, price}` items in EGP |
| `active` | bool | Whether the clinic's entry link opens |
| `urgentSlotsPerDay` | number | Urgent visits the clinic takes in a day |
| `subscriptionStartedAt` | timestamp | When the current paid month started |
| `subscriptionEndsAt` | timestamp | The day the paid month ends |

The subscription is one paid month per clinic, sold outside the app (Vodafone
Cash, confirmed by hand). The owner gives a clinic its month from the owner's
clinic screen; a new clinic starts with one. Only an admin writes these two
fields, and every write to a clinic already needs the admin account, so a
clinic cannot extend itself by writing to Firestore directly.

A clinic whose `subscriptionEndsAt` has passed stops taking bookings: the
security rules refuse the booking on the slot and on the appointment, so the
check does not depend on the client. Nothing is deleted; the clinic's doctors,
slots and appointments stay as they are. A clinic with no `subscriptionEndsAt`
at all predates the subscription and stays open.

## Relationships

- `users/{uid}` and `doctors/{uid}` share the same ID for doctor accounts.
- A slot belongs to one doctor (`doctorId`) and, once booked, to one
  appointment (`appointmentId`) and one patient (`bookedBy`).
- An appointment links one patient, one doctor, and one slot; the slot is
  freed (status back to `available`) when the appointment is cancelled or
  rescheduled, inside the same Firestore transaction.
- A waiting entry points at the doctor whose line it is and, while an offer is
  open, at the freed slot it offers. Taking the offer creates an appointment
  with `source: waiting_list` and closes the entry as `booked`.

## Indexes

Composite indexes are declared in `firestore.indexes.json`:

- `availability_slots`: `doctorId` ASC + `startTime` ASC
- `appointments`: `patientId` ASC + `dateTime` DESC
- `appointments`: `doctorId` ASC + `dateTime` DESC
- `waiting_list`: `patientId` ASC + `createdAt` DESC
- `waiting_list`: `doctorId` ASC + `createdAt` ASC
- `waiting_list`: `doctorId` ASC + `status` ASC + `createdAt` ASC
- `notifications`: `patientId` ASC + `createdAt` DESC

## Security rules summary

`firestore.rules` enforces: users read/edit only their own profile; only the
owning doctor writes a doctor profile or slots; a patient may book only an
`available` slot for themselves or free their own booked slot; appointments
are readable only by their patient and doctor; only an admin writes a clinic
or moves its subscription end date; and a booking is refused when the doctor's
clinic is past its paid month. The database is never left in
open test mode.
