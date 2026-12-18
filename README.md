# हिशोब

Marathi farm-worker ledger. Firestore is the live source of truth; Android and web use Firestore's offline cache and pending writes. The old SQLite/IndexedDB database is opened only by the one-time import screen under **Backup and sync**.

## Firebase project setup

1. Create a Firebase project and a Firestore database. Enable **Google** under Authentication → Sign-in providers.
2. Register Android package `in.hishob.hishob`, download `google-services.json`, and place it at `android/app/google-services.json`.
3. Add both the debug and release SHA-1 fingerprints in Firebase Project settings → Android app. The Firebase Console can then regenerate `google-services.json` with the Google OAuth client.
4. For Android Google sign-in, provide the Web OAuth client ID at build/run time as `GOOGLE_SERVER_CLIENT_ID`. For web, register the web app and provide the four required Firebase values below. Add localhost and the production domain to Firebase Authentication → Authorized domains.
5. Papa's first Google sign-in creates the Firebase UID. Set `PAPA_UID` for release builds and replace `REPLACE_WITH_PAPA_UID` in `firestore.rules` with that exact UID before publishing rules. The client-side UID setting is only an extra guard; Firestore rules enforce access.

Run the web app (Firebase values are from Project settings → Your apps):

```powershell
flutter run -d chrome `
  --dart-define=FIREBASE_API_KEY=your-api-key `
  --dart-define=FIREBASE_APP_ID=your-web-app-id `
  --dart-define=FIREBASE_SENDER_ID=your-project-number `
  --dart-define=FIREBASE_PROJECT_ID=your-project-id `
  --dart-define=FIREBASE_AUTH_DOMAIN=your-project.firebaseapp.com
```

Run/build Android with `google-services.json` and the Web OAuth client ID:

```powershell
flutter run `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-oauth-client-id

flutter build apk --release `
  --dart-define=GOOGLE_SERVER_CLIENT_ID=your-web-oauth-client-id `
  --dart-define=PAPA_UID=your-papa-uid
```

Firebase values and OAuth IDs identify the Firebase app; never put a service-account key in the app. For web builds, also add `--dart-define=PAPA_UID=your-papa-uid` after retrieving the UID from Authentication.

## Data model and behavior

- Documents live under `users/{uid}/subjects`, `workers`, and `entries`.
- Money is persisted as integer paise. Weight and each bag quantity are integer grams. The UI rounds money to the nearest paisa and kilogram values to the nearest gram.
- Each entry keeps its own rate and final amount. Old entries do not change when rates change.
- In crate mode, one arrival is one crate: every crate entry adds exactly one to the worker's total, and the ledger labels them in sequence (`1`, `2`, `3`, ...). The count entered by older versions is treated as a crate ordinal during import, not added to the next ordinal.
- Deletions set `deleted: true`; totals include only active entries. Balances are calculated from entries and are not stored.
- UUID document IDs prevent a retry from creating a duplicate. Firestore document metadata drives the pending-sync count.
- Sign-out is blocked while writes are pending. Android uninstall itself cannot be intercepted; wait for the pending count to reach zero before removing the app or its local cache.

## One-time import from the old app

Sign in with Papa's Google account, open **Backup and sync**, and review the old SQLite/IndexedDB subject, worker, entry counts and totals. Export the old ledger CSV first, then start import. Import preserves existing IDs, converts rupees to paise and kg to grams, and stops if a same-ID cloud record exists that was not created by this importer. The old database is left untouched. If a large import is interrupted, the marked importer records can be safely skipped on retry.

Keep the exported CSV as an independent recovery copy. The app also offers a CSV export of current Firestore records for saving to the phone or Drive.

## Firestore rules and indexes

Replace the UID placeholder in [`firestore.rules`](firestore.rules) before deploying. Index definitions are in [`firestore.indexes.json`](firestore.indexes.json).

```powershell
firebase deploy --only firestore:rules,firestore:indexes
```

## Weekly managed backup

This setting must be created in the actual Firebase/Google Cloud project by its owner; it cannot be activated from this source tree because no project ID or console credentials were supplied. After billing and backup permissions are configured, create a weekly schedule (up to 14 weeks of retention):

```powershell
firebase firestore:backups:schedules:create `
  --database="(default)" `
  --recurrence="WEEKLY" `
  --retention="8w" `
  --day-of-week="SUNDAY" `
  --project="your-project-id"
```

Confirm with `firebase firestore:backups:schedules:list --database="(default)" --project="your-project-id"`. Managed Firestore backups require the project's billing and the appropriate backup-schedule IAM permission. See [Firebase scheduled backups](https://firebase.google.com/docs/firestore/backups).

## App checks

After Firebase setup, verify airplane-mode saves/relaunch, automatic sync and deduplication, same-account restore on another phone, denied access for another UID, all wage/payment types and soft-delete totals. Those device/cloud checks need the real Firebase project and are not run against an unconfigured local checkout.
