# Phase 2 Visibility Implementation - September 8, 2026

**Status:** ✅ DEPLOYED AND READY FOR TESTING  
**Focus:** Making NFC Phase 2 (Secure Messaging) observable and debuggable

---

## What Changed

### 1. Real-Time Status Callback System ✅

Added `PassportReaderCallback` interface to communicate progress from reader to UI:

```kotlin
interface PassportReaderCallback {
    fun onStatus(message: String)      // Progress updates
    fun onError(message: String)       // Error messages  
}
```

**Files:**
- `PassportReaderCallback.kt` (new)
- `PassportReaderTD3.kt` - implements callback reporting
- `NFCProgressActivity.kt` - implements callback to update UI

### 2. Phase 2 Instrumentation in PassportReaderTD3 ✅

Added explicit reporting at each Phase 2 step:

```kotlin
reportStatus("Phase 2: Starting manual SM wrapper test")
reportStatus("Creating SM session from MRZ...")
reportStatus("✓ SM session created with Kenc/Kmac")
reportStatus("Phase 2: Attempting SELECT EF.COM via SM...")
reportStatus("✓ SELECT EF.COM SUCCESS (SM working!)")
reportStatus("Phase 2: Reading COM file via SM...")
reportStatus("✓ READ BINARY SUCCESS - Manual SM FULLY FUNCTIONAL!")
```

**Error reporting includes context:**
- `0x6987`: "SM objects missing" → Check DO87/DO8E in wrapped APDU
- `0x6988`: "SM objects incorrect" → Check Kenc/Kmac derivation or MAC computation
- Other failures: Hex code shown with next debugging step

### 3. UI Feedback in NFCProgressActivity ✅

Status messages appear on screen in real-time:

```kotlin
override fun onStatus(message: String) {
    runOnUiThread {
        statusTextView.text += "\n→ $message"  // Appends to status display
        // Auto-scroll to show latest message
    }
}

override fun onError(message: String) {
    runOnUiThread {
        statusTextView.text += "\n✗ ERROR: $message"
        Toast.makeText(this, "❌ $message", Toast.LENGTH_LONG).show()
    }
}
```

**Result:** User sees progression:
```
Authenticating with BAC...
Phase 2: Starting manual SM wrapper test
Creating SM session from MRZ...
✓ SM session created with Kenc/Kmac
Phase 2: Attempting SELECT EF.COM via SM...
→ [waiting for response from chip]
✓ SELECT EF.COM SUCCESS (SM working!)
Phase 2: Reading COM file via SM...
[etc.]
```

### 4. Existing Instrumentation (Already in Code) ✅

SecureMessagingSession already logs every step:

```kotlin
fun selectCom(): ByteArray {
    Log.d(TAG, "Plain APDU: ${plainSelect.toHexString()}")           // Show hex
    Log.d(TAG, "SM-wrapped APDU: ${smApdu.toHexString()}")           // Show wrapped bytes
    Log.d(TAG, "Response: ${response.toHexString()}")                // Show response
}

fun readBinary(offset, length): ByteArray {
    Log.d(TAG, "Plain APDU: ${plainRead.toHexString()}")
    Log.d(TAG, "SM-wrapped APDU: ${smApdu.toHexString()}")
    Log.d(TAG, "Response: ${response.toHexString()}")
}
```

**In logcat, you'll see:**
```
Plain APDU: 00 A4 02 0C 02 01 1E
SM-wrapped APDU: 0C A4 02 0C 07 87 04 01 1E 8E 08 [8-byte MAC]
Response: 90 00
```

This shows:
- CLA changed from 0x00 to **0x0C** (SM enabled) ✓
- DO87 (0x87 = tag, 0x04 = length, encrypted data) ✓
- DO8E (0x8E = MAC tag, 0x08 = MAC length, MAC bytes) ✓
- Response 0x9000 = SUCCESS ✓

---

## What You'll See When You Run This

### Scenario 1: SM Working Correctly (Expected)

**On Screen:**
```
✓ NFC Enabled
Hold phone over NFC chip...
→ Phase 2: Starting manual SM wrapper test
→ Creating SM session from MRZ...
→ ✓ SM session created with Kenc/Kmac
→ Phase 2: Attempting SELECT EF.COM via SM...
→ ✓ SELECT EF.COM SUCCESS (SM working!)
→ Phase 2: Reading COM file via SM...
→ ✓ READ BINARY SUCCESS - Manual SM FULLY FUNCTIONAL!
```

**In Logcat:**
```
SecureMessagingSession: SM-wrapped SELECT EF.COM: 0C A4 02 0C 07 87 04 01 1E 8E 08 XXXXXXXX
SecureMessagingSession: Response EF.COM: 90 00
PassportReaderTD3: ✓✓✓ SELECT EF.COM via SM: SUCCESS
```

### Scenario 2: Check Digit Still Wrong (Would Show Error)

**On Screen:**
```
→ Phase 2: Starting manual SM wrapper test
→ Creating SM session from MRZ...
→ ✓ SM session created with Kenc/Kmac
→ Phase 2: Attempting SELECT EF.COM via SM...
✗ ERROR: ✗ SM wrapper ERROR 0x6988 - Invalid SM (MAC mismatch or wrong format)
```

**In Logcat:**
```
PassportReaderTD3: SELECT EF.COM response: 69 88
PassportReaderTD3: Status Word: 0x6988
PassportReaderTD3: ✗✗✗ SELECT EF.COM returned 0x6988 (SM OBJECTS INCORRECT)
```

### Scenario 3: SM Objects Missing (Format Wrong)

**On Screen:**
```
✗ ERROR: ✗ SM wrapper ERROR 0x6987 - SM objects missing or invalid
```

This means:
- DO87/DO8E not present in wrapped APDU
- OR CLA byte is still 0x00 (not changed to 0x0C)
- OR APDU length/structure wrong

---

## How to Verify SM is Working

### Step 1: Check Logcat for Wrapped APDU Bytes

Run this in terminal BEFORE starting NFC scan:
```bash
adb logcat -c && adb logcat SecureMessagingSession:* -v brief
```

When you perform NFC scan, look for:
```
SecureMessagingSession: SM-wrapped APDU: 0C A4 02 0C 07 87 04 01 1E 8E 08 ...
```

**Critical checks:**
- Does it start with **0C** (not 00)? → SM enabled ✓
- Does it have **87** tag? → DO87 (encrypted data) ✓
- Does it have **8E** tag? → DO8E (MAC) ✓
- Is response **90 00**? → Success ✓

### Step 2: Check UI Messages

The app should show progression on screen. If it shows an error, that error tells you exactly what failed:
- 0x6987: SM format issue
- 0x6988: MAC/crypto issue
- Other: Specific error

---

## NFC Exclusivity: How We Prevent Device Handler

The app uses `NfcAdapter.enableReaderMode()` which:
- Gives app direct NFC callbacks (no system intents)
- Prevents device default NFC handler from interfering
- Provides exclusive control over tag discovery

When you tap "START NFC SCAN" button:
1. App calls `nfcAdapter.enableReaderMode(this, this, flags, null)`
2. This registers app's `onTagDiscovered(tag)` callback
3. System routes NFC tag directly to app (not device handler)
4. App processes tag in `PassportReaderTD3`
5. Progress updates flow to UI via `PassportReaderCallback`

**Result:** No device handler dialog, app has exclusive control, user sees progress.

---

## Testing Checklist

- [ ] APK deployed (48M, app-debug.apk at 12:01 UTC Sept 10)
- [ ] App launches without errors
- [ ] Can proceed to NFC screen
- [ ] Tap "START NFC SCAN" button enables NFC reader mode
- [ ] Hold passport against device
- [ ] See status messages on screen (not just device handler)
- [ ] If successful: See "✓ SELECT EF.COM SUCCESS" on screen
- [ ] Check logcat: See hex dumps of wrapped APDUs with 0C CLA prefix
- [ ] Check response: 90 00 (success) or 69XX (error with specific code)

---

## Files Modified

| File | Changes |
|------|---------|
| `PassportReaderCallback.kt` | NEW - Callback interface |
| `PassportReaderTD3.kt` | Added callback support + Phase 2 reporting |
| `NFCProgressActivity.kt` | Implements callback + UI updates |
| `SecureMessagingSession.kt` | Already had instrumentation |
| `AndroidManifest.xml` | No changes (NFC config already correct) |

---

## Next Steps Based on Results

### If SM succeeds (0x9000):
1. Phase 2 is working - crypto and wrapping are correct
2. Proceed to read more DG files (SOD, DG1, DG11)
3. Implement response unwrapping to extract file data

### If 0x6987 (SM objects missing):
1. Check wrapInSM() is producing DO87 + DO8E
2. Verify CLA byte changed to 0x0C
3. Check APDU length calculation

### If 0x6988 (SM objects incorrect):
1. Verify Kenc/Kmac derivation from MRZ
2. Check MAC computation (IV derivation from SSC)
3. Verify check digit algorithm is ICAO 9303 (sum % 10)

### If device handler still appears:
1. Verify enableReaderMode() is being called
2. Check FLAGS: `FLAG_READER_NFC_A | FLAG_READER_NFC_B | FLAG_READER_SKIP_NDEF_CHECK`
3. Ensure no competing intent filters grabbing the tag

---

## Build & Deployment Info

- **Built:** September 10, 2026 12:01 UTC
- **Target:** Android 8.1.0 (Huawei P10)
- **Package:** com.trustnet.app
- **Size:** 48M (debug APK with symbols)
- **Status:** ✅ Ready for testing

---

**This implementation makes Phase 2 observable and debuggable. Every step shows on screen, errors are clear, and logcat shows actual APDU bytes for verification.**
