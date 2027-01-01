# NFC Authentication - Reader Selection Diagnostic Test Plan

**Status:** APK with enhanced diagnostic logging installed (Aug 14 12:36)

---

## The User's Critical Insight

The error **SW=0x6D00 at GET CHALLENGE** definitively means:
- **GET CHALLENGE is a PACE protocol command** (for ID Cards/TD1)
- **If PACE reader is selected for a BAC-only passport, this exact error occurs**
- **Conversely, if BAC reader is selected for an ID card expecting PACE, different error would occur**

**Root Cause:** Either:
1. **Wrong reader being selected** (PACE when should be BAC, or vice versa)
2. Key format issue when calling JMRTD (we verified JMRTD expects SecretKeySpec - our code is correct)

---

## What We Changed

### Enhancement 1: Explicit Reader Selection Logging
**File:** `NFCProgressActivity.kt`

Added crystal-clear logging to show **exactly which reader is instantiated**:

```kotlin
"PASSPORT" → {
    Log.d(TAG, "✓✓✓ MATCHED 'PASSPORT' → USING TD3 BAC READER ✓✓✓")
    Log.d(TAG, "READER SELECTED: PassportReaderTD3 (BAC authentication for passports)")
    readerTD3 = PassportReaderTD3()
}

"ID", "ID_CARD" → {
    Log.d(TAG, "✓✓✓ MATCHED 'ID' or 'ID_CARD' → USING TD1 PACE READER ✓✓✓")
    Log.d(TAG, "READER SELECTED: JmrtdPassportReaderPace (PACE authentication for ID cards)")
    readerPace = JmrtdPassportReaderPace()
}

else → {
    Log.e(TAG, "🔴 NO MATCH! Unknown document type: '$documentType'")
    Log.e(TAG, "    DEFAULTING TO ID CARD (PACE) - THIS WILL CAUSE SW=0x6D00 IF PASSPORT")
}
```

### Enhancement 2: Verified Key Format
**File:** `PassportReaderTD3.kt`

Confirmed JMRTD's `doBAC()` **expects SecretKeySpec objects** (not raw bytes):
```kotlin
val kencKey = SecretKeySpec(kenc, 0, kenc.size, "AES")
val kmacKey = SecretKeySpec(kmac, 0, kmac.size, "AES")
passportService.doBAC(kencKey, kmacKey)  // ✓ Correct
```

---

## Test Procedure (Run This Now)

### Step 1: Clear Logs
```bash
adb logcat -c
```

### Step 2: Start App
On device: Launch TrustNet app

### Step 3: Test With Passport (TD3 - 2 MRZ Lines)
1. Select "Passport" in DocumentTypeActivity
2. Scan your passport document with camera
3. **Confirm the extraction screen shows** exactly 2 MRZ lines
4. Press "Confirm"
5. You should see in logcat:
   ```
   ConfirmationActivity: 🔍 AUTO-DETECTED document type: 'Passport'
   ConfirmationActivity: Detecting document type from MRZ line count: 2 lines
   ConfirmationActivity: → 2 lines = TD3 Format (Passport)
   NFCProgressActivity: ✓✓✓ MATCHED 'PASSPORT' → USING TD3 BAC READER ✓✓✓
   NFCProgressActivity: READER SELECTED: PassportReaderTD3 (BAC authentication for passports)
   ```
6. Hold passport to NFC reader
7. **Expected Result:** SW=0x9000 (success) or different error, NOT SW=0x6D00

### Step 4: Capture Logs After Failure
```bash
adb logcat -d > passport_nfc_test.txt
adb logcat -d | grep -E "(AUTO-DETECTED|READER SELECTED|MATCHED|BAC|GET CHALLENGE|SW=)" > passport_key_logs.txt
```

---

## Critical Log Patterns to Look For

### Pattern 1: Auto-Detection Happened
**GOOD:**
```
ConfirmationActivity: 🔍 AUTO-DETECTED document type: 'Passport'
ConfirmationActivity: Detecting document type from MRZ line count: 2 lines
```

**BAD (not found):**
- Auto-detection didn't run
- Check if OCR failed (empty MRZ lines)

### Pattern 2: Reader Selected Correctly
**GOOD FOR PASSPORT:**
```
NFCProgressActivity: ✓✓✓ MATCHED 'PASSPORT' → USING TD3 BAC READER ✓✓✓
NFCProgressActivity: READER SELECTED: PassportReaderTD3 (BAC authentication for passports)
```

**BAD FOR PASSPORT:**
```
NFCProgressActivity: ✓✓✓ MATCHED 'ID' or 'ID_CARD' → USING TD1 PACE READER ✓✓✓
NFCProgressActivity: READER SELECTED: JmrtdPassportReaderPace (PACE authentication for ID cards)
```
→ If you see this for a passport, **THAT'S the bug** - wrong reader selected

### Pattern 3: No Match (Fallback)
**If you see:**
```
NFCProgressActivity: 🔴 NO MATCH! Unknown document type: '...'
NFCProgressActivity: DEFAULTING TO ID CARD (PACE) - THIS WILL CAUSE SW=0x6D00 IF PASSPORT
```
→ Document type value was corrupted or unexpected

### Pattern 4: NFC Authentication
**Look for either:**
- ✓ `BAC SUCCESS - Secure Messaging active` (success)
- ✗ `GET CHALLENGE` (PACE protocol - wrong reader for passport)
- ✗ `SW=0x6D00` (unsupported command)

---

## Expected Outcomes

### If Passport Test Succeeds
✓ Auto-detection working  
✓ Reader selection working  
✓ BAC authentication working  
→ Move to testing ID Card (3 MRZ lines)

### If Passport Test Fails with SW=0x6D00 at GET CHALLENGE
🔴 **Wrong reader is still being selected** (PACE instead of BAC)

**Possible causes:**
1. `detectDocumentTypeFromMRZ()` not being called
2. OCR failed (empty MRZ lines)
3. `documentType` value corrupted in intent extras
4. MRZ line count detection logic wrong (should be 2 for passports)

**How to debug:**
- Look for auto-detection logs (Pattern 1)
- Check MRZ line count in ConfirmationActivity
- Verify documentType value in NFCProgressActivity logs
- Check byte array output: `Bytes: ${documentType.map { it.code }.toList()}`

### If Error Changes or Different Problem
Document exact error from logcat and compare against expected scenarios

---

## Commands to Run (Copy-Paste)

```bash
# Clear and prepare for test
adb logcat -c && sleep 1

# After NFC test fails, collect all logs
adb logcat -d > full_nfc_test.txt

# Filter for diagnostic messages
adb logcat -d | grep -E "(AUTO-DETECTED|READER SELECTED|MATCHED|BAC|GET CHALLENGE|SW=0x)" > diagnostic_keys.txt

# Show both files
echo "=== Full Logs ===" && wc -l full_nfc_test.txt
echo "=== Key Diagnostic Lines ===" && cat diagnostic_keys.txt
```

---

## If It Still Fails

Once you run this test with the enhanced logging, we'll have clear answers to:

1. **Is auto-detection running?**
   - Look for "🔍 AUTO-DETECTED" message
   
2. **What is the documentType value?**
   - Check byte array in NFCProgressActivity logs
   
3. **Which reader is being selected?**
   - Look for "READER SELECTED:" message
   
4. **Is that the right reader for the document?**
   - 2 MRZ lines → Should use TD3 BAC reader
   - 3 MRZ lines → Should use TD1 PACE reader

This will give us the definitive answer to where the bug actually is.

---

**Next Step:** Run the passport test with these diagnostics and share the logs. The error pattern will immediately reveal whether it's:
- Wrong reader selection
- Auto-detection failure
- Data corruption
- Or something else entirely

---

**APK Details:**
- Built: Aug 14 12:18 UTC
- Installed: Aug 14 12:36 UTC
- Enhanced logging: NFCProgressActivity reader selection
- Key format: Verified correct (SecretKeySpec)
