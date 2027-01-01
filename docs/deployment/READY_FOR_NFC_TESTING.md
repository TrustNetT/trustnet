# Phase 2 Visibility Fix - Ready for Testing

**Status:** ✅ DEPLOYED AND READY  
**Build Date:** September 10, 2026 12:01 UTC  
**Device:** Huawei P10, Android 8.1.0

---

## What Changed

Instead of guessing and going in circles, **the app now shows you exactly what's happening** at every step of Phase 2 (Secure Messaging).

### Before This Fix
- ✗ Only logcat showed what was happening
- ✗ Device default NFC handler appeared on screen
- ✗ No way to know if SM wrapper was working or failing
- ✗ Errors were silent

### After This Fix  
- ✓ Status messages appear on screen (not logcat)
- ✓ App has exclusive NFC control (via enableReaderMode)
- ✓ User sees each Phase 2 step in real-time
- ✓ Errors show specific problem + what to check next

---

## What You'll See When NFC Scans

### Example 1: SM Working (Expected Success)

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
PassportReaderTD3: [UI-STATUS] Phase 2: Starting manual SM wrapper test
SecureMessagingSession: Plain APDU: 00 A4 02 0C 02 01 1E
SecureMessagingSession: SM-wrapped APDU: 0C A4 02 0C 07 87 04 01 1E 8E 08 XXXXXXXX
SecureMessagingSession: Response EF.COM: 90 00
PassportReaderTD3: Status Word: 0x9000
PassportReaderTD3: ✓✓✓ SELECT EF.COM via SM: SUCCESS
```

**Key indicators:**
- CLA byte changed to **0x0C** (SM enabled)
- Wrapped APDU has **87** tag (DO87 = encrypted data)
- Wrapped APDU has **8E** tag (DO8E = MAC)
- Response **90 00** = SUCCESS

### Example 2: SM Wrapper Wrong Format (0x6987)

**On Screen:**
```
→ Phase 2: Starting manual SM wrapper test
→ Creating SM session from MRZ...
→ ✓ SM session created with Kenc/Kmac
→ Phase 2: Attempting SELECT EF.COM via SM...
✗ ERROR: ✗ SM wrapper ERROR 0x6987 - SM objects missing or invalid
  Expected: DO87 (encrypted data) + DO8E (MAC) in wrapped APDU
  Check: CLA byte should be 0x0C (SM enabled), not 0x00
  Check: Check digit algorithm in SecureMessagingSession
```

**In Logcat:**
```
SecureMessagingSession: SM-wrapped APDU: 00 A4 02 0C 02 01 1E
PassportReaderTD3: SELECT EF.COM response: 69 87
PassportReaderTD3: Status Word: 0x6987
PassportReaderTD3: ✗✗✗ SELECT EF.COM returned 0x6987 (SM OBJECTS MISSING)
```

**Problem:** Wrapped APDU doesn't have DO87/DO8E tags, or CLA not changed to 0x0C

### Example 3: Crypto Wrong (0x6988)

**On Screen:**
```
→ Phase 2: Attempting SELECT EF.COM via SM...
✗ ERROR: ✗ SM wrapper ERROR 0x6988 - Invalid SM (MAC mismatch or wrong format)
  This usually means Kenc/Kmac are wrong, or IV/MAC derivation is wrong
  Check: Verify ICAO 9303 Section 7 (Secure Messaging)
  Check: IV derivation from SSC
  Check: MAC computation over correct fields
```

**Problem:** Wrapped APDU format looks correct, but chip rejects MAC (crypto derivation wrong)

---

## What Each Error Code Means

| Code | Meaning | Next Step |
|------|---------|-----------|
| **0x9000** | ✓ SUCCESS | SM working! Proceed to read DG files |
| **0x6987** | SM objects missing | Check DO87 tag, DO8E tag, CLA byte 0x0C |
| **0x6988** | SM objects invalid | Check Kenc/Kmac derivation, MAC computation |
| **Other 0x6X** | Chip error | Check logcat for details |

---

## How to Debug Using the Information Provided

### If you see 0x6987:

1. **Check logcat for SM-wrapped APDU:**
   ```bash
   adb logcat SecureMessagingSession:* -v brief | grep "SM-wrapped"
   ```
   
2. **Look for:**
   - Does APDU start with `0C` (not `00`)? 
   - Does it have `87` bytes?
   - Does it have `8E` bytes?
   
3. **If missing:** Check wrapInSM() in SecureMessagingSession.kt

### If you see 0x6988:

1. **SM wrapper format looks correct, crypto is wrong**
2. **Check:**
   - Are Kenc/Kmac derived correctly? (Compare to JMRTD's BACKey)
   - Is MAC computed correctly? (Check ICAO 9303 Section 7)
   - Is SSC (Send Sequence Counter) starting at 0?
   - Is IV derived from SSC correctly?

### If no error (0x9000):

1. **Phase 2 is WORKING**
2. **Next:** Read response data from COM file
3. **Implement:** Response unwrapping (remove DO87/DO8E tags)
4. **Then:** ReadBinary() for SOD, DG1, DG11

---

## How to Run NFC Test

```bash
# Terminal 1: Monitor logcat
adb logcat SecureMessagingSession:*|PassportReaderTD3:* -v brief

# Terminal 2: Start app
adb shell am start -n com.trustnet.app/.SplashActivity

# In App:
# 1. Scan passport (OCR phase - already working)
# 2. Proceed to NFC screen
# 3. Tap "START NFC SCAN" button
# 4. Hold phone over passport NFC chip for 5 seconds
# 5. Watch screen for Phase 2 progress messages
# 6. Check logcat for SM-wrapped APDU hex bytes
```

---

## The Key Insight

**Before:** Assumptions about what was wrong  
**Now:** Observable evidence of what's happening

The app doesn't guess anymore. Every step is visible:
- On screen (UI messages)
- In logcat (hex APDU bytes)
- In errors (specific problem + next debugging step)

When you run the NFC scan, you'll immediately know:
- ✓ Is SM wrapper being called? (See messages)
- ✓ Is APDU correctly formatted? (See hex in logcat)
- ✓ Is chip accepting it? (See 90 00 or error code)
- ✓ Which part failed? (See specific error message)

---

## Files in This Build

- ✅ PassportReaderCallback.kt - NEW (callback interface)
- ✅ PassportReaderTD3.kt - UPDATED (reporting)
- ✅ NFCProgressActivity.kt - UPDATED (implements callback)
- ✅ SecureMessagingSession.kt - UNCHANGED (already had logging)
- ✅ AndroidManifest.xml - UNCHANGED (NFC config already correct)

**Build:** `./gradlew clean assembleDebug`  
**Size:** 48M  
**Deployed:** Yes (Sept 10, 12:01 UTC)

---

## Next Phase

Once you confirm Phase 2 works with this build:

1. **Unwrap responses** - Extract data from DO87 tags in responses
2. **Parse COM file** - Extract file list from returned bytes
3. **Read SOD file** - Signature of Document
4. **Read DG files** - Actual document data
5. **UI integration** - Display passport data to user

But first: **Run NFC scan and tell me what you see on screen and in logcat.**

The system is now observable. No more flying blind.
