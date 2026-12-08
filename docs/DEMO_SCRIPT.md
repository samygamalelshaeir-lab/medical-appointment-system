# Live Demo Script – P10 Medical Appointment System

Use this order in the presentation. It demonstrates authentication, both
roles, every CRUD operation, and double-booking prevention.

## Before the demo

1. Run the setup in `README.md` (Flutter, Firebase Email/Password auth,
   Firestore, publish `firestore.rules` and `firestore.indexes.json`).
2. Prepare three accounts in advance or create them live:
   - Doctor: `doctor@demo.com`
   - Patient 1: `patient1@demo.com`
   - Patient 2: `patient2@demo.com`
3. Keep the Firebase console open in a browser tab to show the documents
   changing in real time.

## Demo steps

1. **Protected screens:** start the app signed out. The Login screen appears;
   protected screens are unreachable. Try a wrong password and show the error
   message. (Authentication + error handling)
2. **Doctor registration (Create):** register the doctor account, choose the
   Doctor role and a specialty. Show the new `users/{uid}` and
   `doctors/{uid}` documents in the console.
3. **Doctor profile (Update):** open Profile, add bio, clinic, address, and
   fee, then save. Show the updated `doctors` document.
4. **Publish slots (Create):** in the Doctor Dashboard add two future slots.
   Try adding a past or overlapping slot and show the rejection message.
5. **Delete a slot (Delete):** delete one available slot and show it
   disappear from the console.
6. **Patient booking (Read + Create):** log out, register Patient 1, open
   Doctors, filter by specialty, open Doctor Details, pick the remaining
   slot, enter a visit reason, choose a payment method on the Payment screen,
   and confirm. Show the new `appointments` document (approval `pending`,
   payment method recorded) and the slot changing to `booked`.
7. **Double-booking prevention:** log out, log in as Patient 2, open the same
   doctor. The booked slot is no longer offered; explain that booking also
   re-checks the slot inside a Firestore transaction, so even a simultaneous
   attempt is rejected instead of double-booking.
8. **Reschedule (Update):** as Patient 1, reschedule to a new slot (add one
   as the doctor first if needed). Show the old slot freed and the new slot
   booked.
9. **Cancel (Update):** cancel the appointment with the confirmation dialog.
   Show the slot back to `available`.
10. **Doctor approval:** log in as the doctor and open Appointments. The new
    booking shows as pending. Accept it and show the patient's view change to
    accepted; reject a second one to show the slot going back to `available`.
11. **Doctor management:** from the same list, mark an appointment completed.
    Show the status changes.
12. **Persistence:** close and reopen the app; the data is still there because
    it lives in Cloud Firestore.
13. **Payment step:** on the Payment screen, show both methods (Vodafone Cash
    and cash at the clinic) and the note that nothing is charged. For an
    online consultation, show the doctor marking the fee as received.
14. **Online consultation:** as the doctor, add a slot with "Online
    consultation" selected. As the patient, book it and show the "Join video
    call" button opening the meeting link in the browser.
15. **Arabic and English:** switch language from any screen and show the
    layout mirroring to right-to-left, with the same data.
16. **Installable app:** install the site from Chrome on Android ("Add to Home
    screen") or Safari on iPhone (Share, "Add to Home Screen"), and open it
    from the home screen without browser chrome.
17. **Password reset:** on the Login screen, request a password reset for a
    demo account and show the confirmation message (and the email, if
    available).

## Presentation talking points

- Problem and users: patients need real availability without phone calls;
  doctors need control over their schedule.
- Design: 10 screens, role-based navigation, diagrams in `docs/diagrams/`.
- Data: four collections (`users`, `doctors`, `availability_slots`,
  `appointments`) – see `docs/FIRESTORE_STRUCTURE.md`.
- Security: owner- and role-based Firestore rules; no open test mode.
- Reliability: booking/cancel/reschedule are atomic transactions; forms
  validate input; loading, empty, and error states are handled.
