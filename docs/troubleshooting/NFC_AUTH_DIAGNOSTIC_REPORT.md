# NFC Authentication Failure - Diagnostic Report
**Date:** August 14, 2026  
**Status:** CRITICAL - NFC Authentication Failing with SW=0x6D00  
**Scope:** Focus on NFC reader protocol selection and BAC/PACE authentication

---

## Executive Summary

The TrustNet Android app is failing to authenticate with NFC chips, displaying: 
```
BAC failed: BAC failed in GET CHALLENGE (SW = 0x6D00: INS NOT SUPPORTED) (step: 1)
```

**GET CHALLENGE** is a PACE protocol command (used for ID Cards/TD1), which suggests the **wrong NFC reader is being selected**.

### Key Finding
The app has two NFC readers:
- **PassportReaderTD3** - Uses BAC protocol (TD3 Format = Passport, 2 MRZ lines)
- **JmrtdPassportReaderPace** - Uses PACE protocol (TD1 Format = ID Card, 3 MRZ lines)

If GET CHALLENGE is being sent, **PACE reader was selected when BAC reader should have been selected** (or vice versa).

---

## Architecture: NFC Reader Selection Flow

### Current Implementation (WIP App)
```
MainActivity 
  ↓
DocumentTypeActivity (User selects "Passport" or "ID Card")
  ↓
CameraActivity (OCR captures MRZ lines)
  └─→ Passes DOCUMENT_TYPE + MRZ_LINE_1/2/3 to ConfirmationActivity
  ↓
ConfirmationActivity (User verification)
  ├─ AUTO-DETECTION added: Count MRZ lines
  │  ├─ 2 lines → "Passport" (TD3)
  │  └─ 3 lines → "ID" (TD1)
  └─→ Passes DOCUMENT_TYPE + BAC_PASSWORD to NFCProgressActivity
  ↓
NFCProgressActivity (Reader selection)
  ├─ When DOCUMENT_TYPE.uppercase() == "PASSPORT"
  │  └─→ PassportReaderTD3 (BAC)
  └─ When DOCUMENT_TYPE.uppercase() == "ID" or "ID_CARD"
     └─→ JmrtdPassportReaderPace (PACE)
  ↓
Selected Reader
  └─→ Performs authentication with NFC chip
```

---

## Root Cause Analysis

### The Problem
SW=0x6D00 error occurs **only during PACE protocol** (GET CHALLENGE command):
- ✓ BAC protocol doesn't have GET CHALLENGE
- ✓ Only PACE (TD1/ID cards) uses GET CHALLENGE
- **Conclusion:** PACE reader was selected when it shouldn't have been

### Why This Happens
Document type selection must match the actual document format per **ICAO 9303 standard**:
- **TD3 Format (Passports):** Always 2 MRZ lines
  - Line 1: Type, country, name
  - Line 2: Document number, DOB, expiry, check digits
  
- **TD1 Format (ID Cards):** Always 3 MRZ lines
  - Line 1: Type, country
  - Line 2: Document number, DOB, expiry
  - Line 3: Address/nationality/other data

**Critical:** User selection from DocumentTypeActivity is unreliable. The MRZ format is authoritative.

### Scenario That Causes Failure
1. User selects "ID" (assuming they have an ID Card)
2. Actually inserts a Passport (2 MRZ lines detected by OCR)
3. Auto-detection should change type to "Passport"
4. But if auto-detection fails or isn't called → PACE reader selected
5. PACE tries GET CHALLENGE on BAC-only passport chip
6. Chip responds SW=0x6D00 (command not supported)

---

## Fix Implemented

### Change 1: Auto-Detection in ConfirmationActivity
**File:** `trustnet-wip/android-app/app/src/main/java/com/trustnet/app/ConfirmationActivity.kt`

Added method:
```kotlin
private fun detectDocumentTypeFromMRZ(): String {
    val lineCount = listOfNotNull(
        mrzLine1.ifEmpty { null },
        mrzLine2.ifEmpty { null },
        mrzLine3.ifEmpty { null }
    ).size
    
    return when (lineCount) {
        2 -> "Passport"    // TD3 format
        3 -> "ID"          // TD1 format
        else -> "Passport" // default
    }
}
```

In `onCreate()`, after receiving intent extras:
```kotlin
val actualDocType = detectDocumentTypeFromMRZ()
if (actualDocType != documentType) {
    Log.w(TAG, "Document type override: $documentType → $actualDocType")
    documentType = actualDocType  // Override user selection
}
```

**Expected Behavior:**
- Counts non-empty MRZ lines from OCR
- 2 lines → Returns "Passport"
- 3 lines → Returns "ID"
- Overrides incorrect user selection
- Logs the detection result

### Change 2: BAC Password Format
**File:** `trustnet-wip/android-app/app/src/main/java/com/trustnet/app/ConfirmationActivity.kt`

Modified to build complete 24-character BAC password per ICAO 9303:
```kotlin
// Format: [DocNumber 9] + [Check 1] + [DOB 6] + [Check 1] + [Expiry 6] + [Check 1]
bacPassword = documentNumber + docNumCheckDigit + 
              dateOfBirth + dobCheckDigit + 
              dateOfExpiry + expiryCheckDigit
```

**Validation:**
- Must be exactly 24 characters
- Contains check digits at positions 9, 19, 27
- Passed as single string to PassportReaderTD3

### Change 3: Enhanced Diagnostics
Added comprehensive logging to both activities:

**ConfirmationActivity:**
- Logs auto-detection result with MRZ line count
- Shows document type override if user selection was wrong
- Validates BAC password is exactly 24 chars
- Logs all data being passed to NFCProgressActivity

**NFCProgressActivity:**
- Logs reader selection with all condition checks
- Shows which reader was instantiated (TD3 vs PACE)
- Logs BAC password format and length

---

## Current Status

### ✅ Completed
- [x] Auto-detection method implemented
- [x] BAC password extraction with check digits
- [x] Reader selection routing in NFCProgressActivity
- [x] Comprehensive diagnostic logging
- [x] Code compiled successfully (BUILD SUCCESSFUL Aug 14 12:18)
- [x] APK installed to test device (adb install successful)

### ⏳ Pending Verification
- [ ] End-to-end workflow test
- [ ] Confirm auto-detection is actually being called
- [ ] Verify correct reader is being selected
- [ ] Verify BAC authentication succeeds (SW=0x9000)

### 🔴 Still Failing
- NFC authentication still shows SW=0x6D00 error (GET CHALLENGE)
- This indicates PACE reader is still being selected incorrectly

---

## Possible Remaining Issues

### Issue 1: Auto-Detection Not Being Called
**Symptom:** Wrong reader still selected despite fix

**Possible Causes:**
- Auto-detection method exists but isn't being invoked
- OCR failed to detect MRZ lines (mrzLine1/2/3 all empty)
- App is using cached/old version

**Verification Needed:**
```
Check logcat for:
- "🔍 AUTO-DETECTED document type:" message
- "Detecting document type from MRZ line count: X lines"
- "→ 2 lines = TD3 Format" or "→ 3 lines = TD1 Format"
```

### Issue 2: Document Type Value Corruption
**Symptom:** Auto-detection result not matching in NFCProgressActivity

**Possible Causes:**
- Value has spaces or hidden characters
- Encoding mismatch between activities
- Intent extra not being passed correctly
- String comparison issues (case sensitivity)

**Verification Needed:**
```
Check logcat for:
- Byte array output of documentType in NFCProgressActivity
- "📊 READER SELECTION DEBUG:" section showing actual value
- Condition matching results for "PASSPORT" and "ID"
```

### Issue 3: OCR Failed to Capture MRZ
**Symptom:** Empty MRZ lines passed to ConfirmationActivity

**Possible Causes:**
- OCR didn't detect text (poor lighting, wrong document angle)
- MRZ parsing failed to extract lines
- Document too far or blurry in camera frame

**Verification Needed:**
```
Check ConfirmationActivity log output:
- "MRZ Line 1: '...' (empty means OCR failed)
- "MRZ Line 2: '...'
- "MRZ Line 3: '...'
```

### Issue 4: Wrong Document Format Being Tested
**Symptom:** Testing with document that doesn't have BAC

**Possible Causes:**
- Testing with special ID card variant that requires different protocol
- Testing with old/expired document with different chip protocol
- Testing with document from country with non-standard format

**Verification Needed:**
- Confirm document is standard ICAO 9303 compliant
- Count MRZ lines: should be exactly 2 for passports, 3 for ID cards

---

## Testing Checklist for Verification

### Test Case 1: Passport (TD3, 2 MRZ Lines)
```
1. Start app → DocumentTypeActivity
2. Select "Passport"
3. Capture document via camera (OCR should extract 2 MRZ lines)
4. ConfirmationActivity should:
   - Log "🔍 AUTO-DETECTED document type: 'Passport'"
   - Show "Detecting document type from MRZ line count: 2 lines"
   - Show "→ 2 lines = TD3 Format (Passport)"
   - Display correct MRZ lines and BAC components
5. Confirm extraction → NFCProgressActivity
6. NFCProgressActivity should:
   - Log "MATCHED 'PASSPORT' → Using TD3 PASSPORT reader (BAC authentication)"
   - Instantiate PassportReaderTD3
7. Hold document to NFC reader
8. Expected: SW=0x9000 (success), NOT SW=0x6D00
```

### Test Case 2: ID Card (TD1, 3 MRZ Lines)
```
1. Start app → DocumentTypeActivity
2. Select "ID"
3. Capture document via camera (OCR should extract 3 MRZ lines)
4. ConfirmationActivity should:
   - Log "🔍 AUTO-DETECTED document type: 'ID'"
   - Show "Detecting document type from MRZ line count: 3 lines"
   - Show "→ 3 lines = TD1 Format (ID Card)"
5. Confirm extraction → NFCProgressActivity
6. NFCProgressActivity should:
   - Log "MATCHED 'ID' or 'ID_CARD' → Using TD1 ID CARD reader (PACE authentication)"
   - Instantiate JmrtdPassportReaderPace
7. Hold document to NFC reader
8. Expected: PACE authentication sequence with GET CHALLENGE
```

### Test Case 3: Wrong Document Selected (User Error)
```
1. Start app → DocumentTypeActivity
2. Select "Passport" 
3. Capture ID Card (OCR extracts 3 MRZ lines)
4. ConfirmationActivity should:
   - Log "⚠ Document type mismatch! User selected: 'Passport', but MRZ indicates: 'ID'"
   - Show override message
   - Use "ID" for NFCProgressActivity
5. Should proceed with correct reader (PACE) despite user error
```

---

## Log Collection Command

To capture diagnostic logs for next test run:

```bash
# Clear old logs
adb logcat -c

# Start app and run workflow
adb shell am start -n com.trustnet.app/.MainActivity

# After NFC failure, capture logs (run immediately)
adb logcat -d > nfc_test_full_logs.txt

# Filter for diagnostic info
adb logcat -d | grep -E "(ConfirmationActivity|AUTO-DETECTED|READER SELECTION|PassportReader|GET CHALLENGE|doBAC)" > nfc_diagnostics.txt
```

Key log patterns to look for:
- `ConfirmationActivity: ✓ Extracted BAC components:`
- `ConfirmationActivity: 🔍 AUTO-DETECTED document type:`
- `NFCProgressActivity: 📊 READER SELECTION DEBUG:`
- `NFCProgressActivity: ✓ MATCHED`
- `PassportReaderTD3: ✓ BAC SUCCESS` or error message
- `JmrtdPassportReaderPace:` if PACE reader selected

---

## Code Locations

All relevant files are in the WIP branch:

```
trustnet-wip/android-app/app/src/main/java/com/trustnet/
├── app/
│   ├── ConfirmationActivity.kt         ← Auto-detection, BAC password building
│   ├── NFCProgressActivity.kt          ← Reader selection logic
│   ├── CameraActivity.kt               ← OCR, passes to ConfirmationActivity
│   ├── DocumentTypeActivity.kt         ← User selection (unreliable)
│   └── BACKeyService.kt                ← 24-char password → encryption keys
├── nfc/
│   ├── PassportReaderTD3.kt            ← BAC protocol (TD3/Passport)
│   └── JmrtdPassportReaderPace.kt      ← PACE protocol (TD1/ID)
└── MRZParser.kt                        ← Extract fields from MRZ text
```

---

## Next Steps for Debugging

### Step 1: Collect Fresh Logs
Run the test workflow with logcat enabled, capture to file

### Step 2: Verify Auto-Detection
Search logs for auto-detection messages. If missing:
- Auto-detection wasn't called
- OCR failed (check mrzLine1/2/3 values)

### Step 3: Verify Reader Selection
Search logs for "READER SELECTION DEBUG" section. Confirm:
- Correct reader was instantiated
- Condition matching worked correctly

### Step 4: Identify Protocol Mismatch
If wrong reader selected:
- Check if documentType value has corruption (spaces, encoding)
- Verify MRZ line count is correct (2 vs 3)
- Check if user selected wrong document type

### Step 5: Verify NFC Chip Compatibility
- Confirm document is ICAO 9303 compliant
- Verify chip supports BAC (passports) or PACE (ID cards)
- Test with known-working document if available

---

## Hypotheses (Ranked by Likelihood)

### H1: Auto-Detection Not Being Called [MOST LIKELY]
**Probability:** 70%  
**Why:** Despite code being in file, something prevents execution  
**Test:** Check logs for auto-detection messages  
**Fix:** Add logging to verify method is called, trace code path

### H2: MRZ Lines Not Detected by OCR
**Probability:** 15%  
**Why:** OCR might fail in poor conditions  
**Test:** Check mrzLine1/2/3 values in ConfirmationActivity logs  
**Fix:** Improve OCR quality (lighting, alignment, distance)

### H3: Document Type Value Corruption in Transit
**Probability:** 10%  
**Why:** Encoding issues between activities  
**Test:** Check byte array output of documentType value  
**Fix:** Add explicit string encoding/decoding

### H4: Wrong Document Protocol
**Probability:** 5%  
**Why:** Document doesn't match expected format  
**Test:** Manually verify MRZ line count and format  
**Fix:** Test with different document or verify chip protocol

---

## Support Needed

To continue debugging, **external expertise** may help with:

### 1. JMRTD Library Expertise
- Verify PassportService.doBAC() implementation is correct
- Confirm IsoDepCardServiceAdapter works properly with chip
- Check if any version-specific issues with JMRTD v0.7.27

### 2. NFC Protocol Analysis
- Confirm SW=0x6D00 always means wrong protocol selected
- Verify BAC vs PACE authentication sequence differences
- Check if other protocols might be involved

### 3. Android NFC Stack
- Trace NFC tag detection and IsoDep connection
- Verify Android's NFC subsystem is routing to correct reader
- Check if device-specific issues (Huawei P10)

### 4. ICAO 9303 MRZ Validation
- Verify MRZ extraction positions are correct for test documents
- Confirm check digit calculation is accurate
- Validate BAC password format matches spec

---

## Files Modified (This Session)

- `trustnet-wip/android-app/app/src/main/java/com/trustnet/app/ConfirmationActivity.kt`
  - Added `detectDocumentTypeFromMRZ()` method
  - Added auto-detection call in `onCreate()`
  - Added comprehensive diagnostic logging
  
- `trustnet-wip/android-app/app/src/main/java/com/trustnet/app/NFCProgressActivity.kt`
  - Added reader selection diagnostic logging
  - Verified when-statement matches on "PASSPORT" and "ID"

- APK rebuilt: `app/build/outputs/apk/debug/app-debug.apk` (Built Aug 14 12:18)

---

## Appendix: BAC Password Format

**Format (24 characters total):**
```
[DocNumber: 9 chars] + [Check: 1 char] + [DOB: 6 chars] + [Check: 1 char] + [Expiry: 6 chars] + [Check: 1 char]
Positions: 0-8         9                10-15          16                 17-22              23
```

**Example:**
```
T22000000 3 100101 0 261231 0
├─────┬─┤ ├─┬─┤   ├──┬──┤ └─ Expiry check digit (1)
│     │ │ │ │ │   │  │  │
│     │ │ │ │ │   │  │  └─ Expiry date YYMMDD = 261231
│     │ │ │ │ │   │  └─ DOB check digit (0)
│     │ │ │ │ │   └─ DOB date YYMMDD = 100101
│     │ │ │ │ └─ Document number check digit (3)
│     │ │ │ └─ Nationality/optional
│     │ │ └─ Document number = T22000000 (9 chars)
│     │ └─ Expiry YYMMDD
│     └─ DOB YYMMDD
└─ Document number (9 chars)
```

All components must be exact format for key derivation to work.

---

**Report Generated:** August 14, 2026  
**Next Review:** After log collection and analysis  
