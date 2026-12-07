# Local Firebase verification

The Firebase config in this folder is for the disposable `demo-snapara-phase2a` project. Use the pinned CLI, Node.js 24, and the Android Studio JDK available as Java 25 on the Phase 2A workstation. The emulators bind to host loopback. Auth listens on port 19099 and Firestore on port 18080. The Android emulator uses the host alias `10.0.2.2`. All accounts are synthetic and use the reserved `.test` domain. [Firebase Local Emulator Suite](https://firebase.google.com/docs/emulator-suite/connect_auth)

Run the rules and Auth suite from the project directory. The test checks the demo project and emulator addresses before any requests.

```powershell
npm.cmd exec --yes --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "node --test dev/firebase/account-boundary.test.mjs"
```

To run the SDK-driven Flutter test, set the local variant flag for the current process and select an Android emulator from `flutter devices`.

```powershell
$env:SNAPARA_LOCAL_FIREBASE='true'
try {
  npm.cmd exec --yes --package=firebase-tools@15.38.1 -- firebase --config dev/firebase/firebase.json --project demo-snapara-phase2a emulators:exec --only auth,firestore "flutter test --no-pub -d emulator-5554 --flavor local integration_test/local_authentication_test.dart"
} finally {
  Remove-Item Env:SNAPARA_LOCAL_FIREBASE
}
```

For interactive verification, run the CLI with `emulators:start --only auth,firestore` and the same config and project. Set the same local variant flag in the Flutter terminal. Run `flutter run --flavor local -t lib/main_emulator.dart` on an Android emulator. The local variant is debug-only and uses `app.snapara.local`, a demo Firebase configuration, and cleartext access scoped to the emulator host alias. Flutter validates the build flavor and Firebase project before connecting Auth. The existing unflavored app remains the development counter and retains its Firebase configuration. Never use these emulators as a test for live OAuth credentials, mail delivery, or deployed rules.
