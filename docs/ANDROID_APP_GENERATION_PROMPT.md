# TrustNetID Android App — Reverse-Engineered Generation Prompt

**Created**: 2026-12-28
**Source reviewed**: `android-app/` at versionCode 5 / versionName 1.0.2 (21 Kotlin files, ~5,000 lines)
**Purpose**: The request below is what would have to be given to a developer or AI agent to produce the
current app. Part 1 is the prompt itself. Part 2 lists dead code and defects found during the review so
that a regenerated app does not reproduce them.

---

## Part 1 — The prompt

> Build a native Android app called **TrustNet** (package `com.trustnetid.app`) in **Kotlin** using
> classic Activities and XML layouts (no Compose). It is the MVP identity-onboarding client of the
> TrustNet decentralised trust network: the user scans the MRZ of a passport or national ID card with the
> camera, confirms the extracted data, and the app derives a deterministic identity token from it.
>
> ### Build setup
> - Gradle Kotlin DSL, AGP 8.7.x, Gradle 8.9, Kotlin Android plugin, Java/JVM target 21.
> - `compileSdk 36`, `targetSdk 36`, `minSdk 24`. Enable `buildConfig`.
> - Release signing must read **all** values from Gradle properties (never hard-coded):
>   `TRUSTNET_STORE_FILE` (path relative to the parent of the project root), `TRUSTNET_STORE_PASSWORD`,
>   `TRUSTNET_KEY_ALIAS`, `TRUSTNET_KEY_PASSWORD`. No minification.
> - Dependencies: AppCompat 1.6.1, core-ktx 1.12.0, Material 1.10.0, CameraX 1.4.1 (core, camera2,
>   lifecycle, view), ML Kit `text-recognition` 16.0.1 (Latin, bundled), JMRTD 0.7.33 with BouncyCastle
>   `bcprov-jdk18on` 1.71 (exclude `bcprov-jdk15on`).
> - Native libraries must be 16 KB page-size aligned (Google Play requirement).
>
> ### Manifest
> - Permissions: `CAMERA`, `NFC`. Features `android.hardware.camera` and `android.hardware.nfc` required.
> - `SplashActivity` is the launcher. `MainActivity` is `singleTop`, exported, with `TECH_DISCOVERED`
>   (tech filter `IsoDep`/all) and `NDEF_DISCOVERED` intent filters. All other activities not exported.
>
> ### Visual identity
> - App name "TrustNet", subtitle "Decentralized Trust Network".
> - Launcher icon / splash logo: fingerprint in teal-blue (#2196A8-ish) inside a broken ring of three
>   colour arcs (coral, yellow, blue) each ending in a dot (a "network of trust" motif).
> - Every screen has a header: "TrustNet" in bold purple (#6200EE) followed by the version name in grey
>   italic (`VersionInfo.getAppVersion()`).
> - Palette: purple #6200EE, primary blue #1976D2, green #00C853, orange #FF8800, card background
>   #F5F5F5 with #E0E0E0 border. Rounded buttons (filled primary, outline secondary).
>
> ### Screen flow
> ```
> Splash (3 s) → MainActivity (router) → DocumentType → Camera (auto-capture)
>      → Confirmation (review) → Success (token)
> ```
>
> 1. **SplashActivity** — white background, logo, "TrustNet" (large, bold black), subtitle, circular
>    teal progress spinner, and a version line `v<versionName> | built <timestamp>`. Logs detailed
>    version info. After 3 seconds starts `MainActivity` and finishes.
>
> 2. **MainActivity** — router. If launched with NFC result extras (`firstName`, `lastName`,
>    `documentNumber`, `dateOfBirth`, `dateOfExpiry`, `gender`, `nationality`, `success`) it shows the
>    *Scanned Document Information* result screen (Personal Information + Document Details cards, an
>    error box when no data was read, "SCAN AGAIN" button). Otherwise it immediately starts
>    `DocumentTypeActivity` and finishes. Warn with a toast if the device has no NFC.
>
> 3. **DocumentTypeActivity** — title "Select document type", two large buttons: **Identity Card** and
>    **Passport**. Each launches `CameraActivity` with extra `documentType` = `"ID"` or `"Passport"`.
>
> 4. **CameraActivity** — portrait-locked, full-screen CameraX preview (back camera) with a custom
>    `DocumentAlignmentOverlayView` on top:
>    - dark vignette outside a landscape ID-card-shaped frame, coloured corner brackets, rule-of-thirds
>      guide lines, instruction text above and below the frame;
>    - frame colour reflects an `AlignmentQuality` enum: `NOT_DETECTED`, `MISALIGNED`,
>      `PARTIALLY_ALIGNED`, `WELL_ALIGNED` (#FFFF00 yellow → #FF6600 orange → #FFCC00 → #00FF00 green),
>      vignette #7F000000, guide lines #80FFFFFF;
>    - instructions: "Position document in frame", "Adjust document - ensure MRZ is visible",
>      "Almost there... center the document", "✓ Perfect alignment!" plus the hint
>      "Ensure MRZ lines are clearly visible".
>
>    Title "Capture <type> Document". Request camera permission at runtime (finish with a toast if denied).
>    Every **2 seconds** take a still with `ImageCapture` (minimise latency, same target rotation as the
>    preview) to a temp JPEG, decode it, delete the file, and run ML Kit text recognition.
>    - Score alignment from the ML Kit text blocks (count of blocks ≥30 % of the largest block and
>      average block height → 100/75/50/25) and update the overlay.
>    - Extract MRZ lines with `MRZParser.extractMRZLines`. When ≥2 MRZ lines are found: stop capturing,
>      show "✓ Document captured! Review information...", wait 1.5 s, start `ConfirmationActivity` with
>      `DOCUMENT_TYPE`, `MRZ_LINE_1`, `MRZ_LINE_2`, `MRZ_LINE_3`, and finish.
>    - Do **not** trust OCR beyond line extraction here; parsing happens on the confirmation screen.
>
> 5. **ConfirmationActivity** (layout `activity_confirm_mrz`) — title "Verify Document Information",
>    hint "Please verify the extracted information matches your document". Shows First Name, Last Name,
>    Document Number, Date of Birth (YYMMDD), Date of Expiry (YYMMDD); "(not detected)" when empty.
>    Buttons **Retry** (finish → back to camera) and **Confirm & Continue**.
>    - Apply position-aware OCR correction to MRZ line 2 (letters that must be digits: t/T/l/L/I→1,
>      O/o→0, Z/z→2, S/s→5, G/g→6, B/b→8) before parsing.
>    - **Auto-detect the document format from the number of MRZ lines** and let it override the user's
>      choice: 2 lines = TD3 passport, 3 lines = TD1 ID card.
>    - **Passport (TD3, 2×44)**: names from line 1 (`SURNAME<<GIVEN<NAMES`, `<` → space), document
>      number line 2 [0..9), check digit [9], DOB [13..19) + check [19], expiry [21..27) + check [27],
>      nationality [27..30). Build the 24-char ICAO 9303 BAC password
>      `docNo(9)+check+DOB(6)+check+expiry(6)+check` (logged; kept for the future NFC step).
>    - **ID card (TD1, 3×30)**: document number line 1 [5..15), personal/ID number (e.g. Spanish DNI
>      number) line 1 [15..25) with `<` removed, DOB line 2 [0..6) + check [6], expiry line 2 [8..14),
>      nationality line 2 [15..18), names from line 3 (`SURNAME<<GIVEN<NAMES`).
>    - On Confirm, validate the required fields (passport: both names, document number, DOB, expiry;
>      ID card: ID number, DOB, nationality); on failure show a toast asking the user to retry.
>    - On success generate the token (below) and start `SuccessActivity` with `USER_TOKEN`,
>      `FIRST_NAME`, `LAST_NAME`, `DOCUMENT_NUMBER`, `DATE_OF_BIRTH`, `DATE_OF_EXPIRY`,
>      `NATIONALITY`, `DOCUMENT_TYPE` (`PASSPORT`/`ID_CARD`). The MVP **skips NFC** at this point.
>
> 6. **SuccessActivity** — "Verification complete" screen showing the 64-hex-char token in a
>    monospace card, a summary `"<first> <last>\n<document number>\nDOB: <dob> | Exp: <expiry>"`, and a
>    **Done** button that finishes.
>
> ### Identity token (`UserTokenGenerator`)
> - **Passport**: `SHA-256("firstName|lastName|documentNumber|dateOfBirth|dateOfExpiry")`, lowercase hex.
> - **ID card**: `SHA-256("dateOfBirth|idCardNumber|nationality")` — only immutable fields, so the token
>   survives document renewal and name changes.
> - Short variants: first 16 hex chars, upper-case, for display.
>
> ### NFC chip reading (implemented but not in the MVP flow)
> - `NFCProgressActivity` implementing `NfcAdapter.ReaderCallback`: "Ready to Scan NFC" screen with a
>   **Start NFC Scan** button that enables reader mode (`FLAG_READER_NFC_A | NFC_B | SKIP_NDEF_CHECK`),
>   an "Edit BAC Password (if OCR wrong)" dialog, a progress bar and status text. On tag discovery:
>   disable reader mode, then read via
>   - **TD3**: `PassportReaderTD3` — JMRTD `PassportService` over an `IsoDepCardServiceAdapter`
>     (custom `CardService` wrapping `IsoDep.transceive`), select the eMRTD applet, `doBAC(BACKey)`,
>     read DG1 (MRZ) and DG11 (personal details);
>   - **TD1**: `JmrtdPassportReaderPace` — PACE with the CAN (6 digits printed on the card) using
>     `PaceAuthenticator` / `PaceApduBuilder` / `PaceCryptoUtils` (EF.CardAccess, MSE:Set AT,
>     General Authenticate steps, ECDH, AES-CBC, AES-CMAC), then DG1 and DG2 (face image).
>   - Return the result as extras to `MainActivity`, which shows the result screen.
> - Supporting classes: `BACKeyService` (SHA-1 of the 24-char BAC password), `PassportValidator`
>   (SHA256withECDSA verification, EC P-256 key in AndroidKeyStore), `PassportData` data class.
>
> ### Cross-cutting
> - `VersionInfo` object: version string, version name/code, build type, timestamp, `logVersionInfo()`.
> - Very verbose `Log.d` tracing (with emoji markers) at every step for on-device debugging.
> - No network calls, no persistence: all data lives only in Intent extras for the current session.

---

## Part 2 — Review findings (do not replicate)

### Defects affecting the live MVP flow

| # | Where | Problem | Effect |
|---|-------|---------|--------|
| 1 | `MRZParser.extractMRZLines` | Replaces **every** `O` with `0` in each MRZ line | Names become e.g. `JULI0`; passport document numbers containing `O` are corrupted |
| 2 | `ConfirmationActivity.correctOCRErrors` | Uses TD3 (passport) positions also on TD1 line 2. Positions 13–18 are forced to digits, which covers TD1 nationality [15..18) | Spanish DNI nationality `ESP` → `E5P`; the ID-card **token is computed from the wrong value** |
| 3 | same | Positions 0–2 rewrite `R→P`, `R→A`, `L→I` unconditionally (meant for line 1 of a passport, applied to line 2) | Can corrupt passport document numbers starting with R or containing A/L |
| 4 | Whole parser | ICAO 9303 check digits are extracted but **never verified** | Wrong OCR is accepted; tokens differ between scans of the same document |
| 5 | `ConfirmationActivity` → `SuccessActivity` | ID-card path sends `ID_CARD_NUMBER`, success screen reads `DOCUMENT_NUMBER` | Document number line is blank on the success screen for ID cards |
| 6 | `extractMRZLines` | Accepts any line ≥20 chars containing `<`; no check of 30/44 length or line count | Non-MRZ text can be taken as MRZ; 2-line partial TD1 reads are treated as passports |
| 7 | `VersionInfo.getBuildTimestamp()` | Uses `Date()` at runtime | "built …" on the splash shows the current time, not the build time |
| 8 | `CameraActivity` | Captures full JPEG stills every 2 s to disk instead of using `ImageAnalysis` | Slow detection, unnecessary disk writes of ID images |
| 9 | Passport token | Includes names and expiry date | Token changes on passport renewal (ID-card token was designed to avoid this) |

### Dead / unused code
- `NFCProgressActivity` and the whole `com.trustnetid.nfc` package are unreachable from the MVP flow.
- Two independent PACE implementations exist (`app/PACEAuthenticator.kt` using HKDF, and
  `nfc/pace/*` using MD5 of the CAN). Neither follows the ICAO 9303 PACE key derivation
  (SHA-1/SHA-256 KDF with counter 3); JMRTD's built-in `doPACE` should be used instead.
- `PassportValidator`, `BACKeyService.deriveBACKeyLegacy`, `MRZParser.extractCAN`/`extractFromTD1/TD3`,
  `CameraActivity.extractCANFromVisualData`/`saveBitmapToFile`, `MainActivity.handleNfcIntent`.
- Unused layouts: `activity_main.xml`, `activity_confirmation.xml`, `activity_document_confirmation.xml`.
- Layouts hard-code `v1.0.0` (overwritten at runtime); `strings.xml` holds only 3 strings — no localisation.

### Privacy / security
- Verbose logs print full MRZ lines, names, DOB, document numbers and the BAC password to logcat.
  Strip or guard with `BuildConfig.DEBUG` for release builds.
- Code comments in the **public** repo contain what look like real personal examples (a full name in
  MRZ form, a DNI-format number and a birth date in `MRZParser.kt` / `CameraActivity.kt`). Replace with
  ICAO specimen data (e.g. `ERIKSSON<<ANNA<MARIA`, `L898902C3`).
- `android:allowBackup="true"`.
