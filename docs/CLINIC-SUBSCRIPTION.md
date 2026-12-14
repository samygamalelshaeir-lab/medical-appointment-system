# Clinic subscription: install and run

One thing was added: every clinic now has an **expiry date**. Once that date passes,
booking stops by itself on that clinic, and all the data stays where it is. Only you can
set the date or extend it.

---

## 1. The files

### New files (copy them as they are)
| File | What it does |
|---|---|
| `lib/utils/subscription.dart` | Works out the period: 30 days, how many days are left, and when to say "running out" |
| `lib/widgets/clinic_subscription_banner.dart` | The message the doctor sees above the dashboard |
| `test/clinic_subscription_test.dart` | Tests for the arithmetic (14 tests) |
| `test/admin_clinics_screen_test.dart` | Tests for the clinics screen on a phone, Arabic and English |
| `test/clinic_subscription_banner_test.dart` | Tests for the banner the doctor sees |

### Changed files (replace the old with the new)
| File | What changed |
|---|---|
| `lib/models/clinic_model.dart` | Two new fields: subscription start and end |
| `lib/services/firestore_service.dart` | Renew and stop a subscription, and block booking when a clinic has run out |
| `lib/screens/admin_clinics_screen.dart` | The clinics screen now shows each subscription's state and the renew buttons |
| `lib/screens/booking_screen.dart` | The booking screen now tells the patient the clinic is closed |
| `lib/screens/doctor_dashboard_screen.dart` | The subscription banner on the doctor dashboard |
| `lib/utils/constants.dart` | Where your phone number goes |
| `lib/utils/error_messages.dart` | The "subscription ended" message in Arabic and English |
| `lib/l10n/app_ar.arb` and `lib/l10n/app_en.arb` | The new text in Arabic and English |
| `firestore.rules` | **The most important file**: the block itself, on the server |
| `docs/FIRESTORE_STRUCTURE.md` and `README.md` | Documentation for the new fields |

The `lib/l10n/gen/` folder does not need to be copied, it is generated.

---

## 2. Install steps

1. Copy the files over the project files, with the same paths.
2. In the project folder:
   ```
   flutter pub get
   flutter gen-l10n
   ```
3. **Deploy the Firestore rules** (if you do everything except this step, the screens will
   show the text but booking will not actually stop on the server):
   ```
   firebase deploy --only firestore:rules
   ```
4. Deploy the site:
   ```
   ./build_web.sh
   firebase deploy --only hosting
   ```
   (or `flutter build web` and then `firebase deploy --only hosting`.)

Before you deploy, check you are on the right project: `firebase use --list`.

---

## 3. Make yourself the admin (if you are not set up already)

The clinics screen and the doctor approval screen show for one account only: the one in
the `admins` collection.

1. Firebase Console, **Authentication**, Users: find your email and copy the **UID**.
2. Firebase Console, **Firestore Database**: start a collection called `admins`, document
   name: paste the UID, add any field (for example `name`), Save.
3. Close the app and open it again, and sign in with your account. The profile will show
   **Clinics** and **Doctor approval**.

Important: the rules stop anyone writing to `admins` from the app. It is added from the
console only, so nobody can make themselves an admin.

---

## 4. How to run a subscription for a clinic

- Profile, then **Clinics**.
- Any new clinic gets **30 days** by itself the moment you create it.
- Next to each clinic in the menu:
  - **Renew 30 days**: adds a month. If the clinic still has days left, those days stay
    and the month goes on top, they are not lost. If it has run out, the month starts
    today.
  - **Stop the subscription**: booking stops immediately. Nothing is deleted, and the same
    button brings it back.
  - Copy the link, and delete the clinic.
- Two figures appear at the top of the screen: clinics whose subscription has run out, and
  clinics that will run out within 7 days. Clinics that need attention come to the top of
  the list.

---

## 5. What happens when the month ends

| Who | What they see |
|---|---|
| The doctor | A red banner on the dashboard: "your clinic subscription has ended", plus a WhatsApp button to the support number, and the appointments and data as they were |
| The patient | When they try to book: "booking is closed on this clinic" |
| The server | Refuses any booking on a clinic that has run out, even if someone tries from outside the app |

The doctor can still sign in, see their appointments and edit their profile. What stops is
**new booking** only. In the last 7 days before expiry the doctor sees a notice that the
subscription is ending, so there is time to renew.

---

## 6. Things that need your decision

1. **The support phone number:** it lives in `lib/utils/constants.dart`, in
   `supportPhone`. It shows to a doctor whose subscription has run out as a WhatsApp
   button that opens a chat with support directly. To change it, change that line only.
2. **Old clinics:** ones created before this change have no date, and they **stay
   working** (deliberate, so no clinic shuts down suddenly on the day you deploy). Want to
   close one? Open it and choose "stop the subscription".
3. **The amount:** the app does not record the fee paid, it records the expiry date only.
   If you want a field for the amount, say so and it gets added.

---

## 7. If you want to push the change to GitHub yourself

The change is ready in `clinic-subscription.patch` (with a full copy of the files in the
same folder). The order matters: **take a backup first**, then push.

```
cd project
git checkout main
git pull

# 1) a backup you can return to in a second
git tag before-subscription-2026-12-11
git push origin before-subscription-2026-12-11

# 2) the change
git apply clinic-subscription.patch
flutter pub get
flutter gen-l10n
flutter test          # has to say All tests passed

# 3) push
git add -A
git commit -m "Clinic subscription: one paid month per clinic, booking stops when it ends"
git push origin main
```

If something goes wrong and you want the old code back exactly:

```
git reset --hard before-subscription-2026-12-11
```

## 8. What was tested before delivery

- **70 tests** in the project all pass, including **19** new ones for the subscription
  (the period arithmetic, the clinics screen on a phone, and the doctor banner).
- `flutter analyze`: no notes at all in the changed files.
- `flutter build web` completes and produces the site.
- **The Firestore rules were tested on a local emulator** (17 cases, all passed): a clinic
  that has run out means booking is refused, a working clinic means booking goes through,
  a clinic with no date stays open, the doctor cannot extend themselves, the patient cannot
  extend, and the admin extends normally.
