# NFC Passport Reading Workflow - Diagnostic Report
**Date**: Sept 11, 2026  
**Status**: STUCK - Data extraction not working despite multiple attempts  
**Duration**: 2+ months of circular debugging

---

## Executive Summary

The app successfully authenticates with the NFC chip using BAC (Basic Access Control), but **fails to extract any passport data after authentication succeeds**. The success screen shows empty fields. This has been attempted to be fixed multiple times without identifying the root cause.

---

## Current Workflow (What Actually Happens)

### 1. **OCR Screen** ✅ WORKING
- User scans passport MRZ with camera
- OCR extracts: document number, DOB, expiry
- Extracted values are validated and displayed
- User confirms MRZ data
- **Result**: Passes correct 24-character BAC password to NFC reader

### 2. **NFC Authentication (BAC Phase 1)** ✅ WORKING
- App launches NFCProgressActivity
- Enables NFC reader mode for exclusive control
- User taps passport to phone's NFC reader
- App initiates IsoDep connection with chip
- **BAC Authentication Process**:
  - JMRTD creates BACKey from MRZ components
  - Calls `passportService.doBAC(bacKey)`
  - Chip responds: mutual authentication succeeds (returns 0x9000)
  - **This part WORKS 100%**

### 3. **Data Extraction (Phase 1.5)** ❌ NOT WORKING
After BAC succeeds, code attempts to extract passport data:

```kotlin
val dg1Stream = passportService.getInputStream(PassportService.EF_DG1)
val dg1File = org.jmrtd.lds.icao.DG1File(dg1Stream)
val mrzInfo = dg1File.mrzInfo
documentNum = mrzInfo?.documentNumber?.trim() ?: ""
```

**What should happen**: Extract document number, DOB, expiry, gender, nationality  
**What actually happens**: All fields remain empty strings  
**Why**: Unknown - no error thrown, just empty data returned

### 4. **Success Screen Display** ❌ BROKEN
- Success message shows: "✅ SUCCESS! Data read from chip:"
- Fields displayed:
  - `Name: [empty]`
  - `Document: [empty]`
  - `DOB: [empty]`
  - `Expiry: [empty]`
  - `Gender: [empty]`
  - `Nationality: [empty]`
- Screen visible for 3 seconds
- Then transitions to MainActivity

### 5. **Return to Main Menu** ✅ WORKS
- Activity transitions to MainActivity
- User returns to document type selection screen

---

## What Works vs What Doesn't

| Component | Status | Evidence |
|-----------|--------|----------|
| OCR extraction | ✅ | Correct MRZ components passed to BAC |
| NFC connection (IsoDep) | ✅ | Chip responds to commands |
| BAC authentication | ✅ | Returns 0x9000 (mutual auth success) |
| DG1 file access | ❌ | Returns empty fields or null |
| DG11 file access | ❌ | Not tested (depends on DG1 working first) |
| UI screen display | ✅ | Shows for 3 seconds as intended |
| Activity transitions | ✅ | Successfully returns to MainActivity |

---

## Root Cause Analysis

### Why DG1 Extraction Fails

**Hypothesis 1**: Stream is null or empty
```kotlin
val dg1Stream = passportService.getInputStream(PassportService.EF_DG1)
// dg1Stream might be null → DG1File() throws exception → caught silently
```

**Hypothesis 2**: DG1File parsing fails
```kotlin
val dg1File = org.jmrtd.lds.icao.DG1File(dg1Stream)
// Parser might fail due to corrupted stream or unexpected format
```

**Hypothesis 3**: mrzInfo is null
```kotlin
val mrzInfo = dg1File.mrzInfo
// mrzInfo might be null → all field extractions return empty
```

**Hypothesis 4**: JMRTD version incompatibility
- The JMRTD library version used might not support `mrzInfo` property
- Or the API might have changed between versions

### Why My Previous "Fixes" Didn't Work

1. **Timing Fix (2-second delay)**: 
   - Added 2-second display delay
   - Did nothing because data was already empty before screen showed
   - Just made empty screen stay longer

2. **Data Display Fix (showing extracted fields)**:
   - Formatted empty strings for display
   - Still showed empty because extraction never worked
   - User could now see nothing is being extracted

3. **DG1 Extraction Code**:
   - Added code to extract DG1
   - Code runs but returns empty values
   - Silent failure - exception caught but not logged in detail
   - No way to know if stream is null, parsing failed, or mrzInfo is null

---

## Current Code Issues

### Problem 1: Silent Failures
```kotlin
try {
    val dg1Stream = passportService.getInputStream(PassportService.EF_DG1)
    val dg1File = org.jmrtd.lds.icao.DG1File(dg1Stream)
    val mrzInfo = dg1File.mrzInfo
    
    documentNum = mrzInfo?.documentNumber?.trim() ?: ""  // Silently becomes ""
} catch (e: Exception) {
    Log.w(TAG, "  ⚠ DG1 read failed: ${e.message}")  // Message not shown to user
}
```

**Issue**: If any step fails, variables remain empty. No detail about which step failed.

### Problem 2: No Verification of Success
```kotlin
// Logs show extraction "succeeded" even if all fields are empty
Log.d(TAG, "✓ DG1 read successfully")
Log.d(TAG, "  Document Number: $documentNum")  // Prints: "Document Number: "
```

### Problem 3: Null Check Logic
```kotlin
documentNum = mrzInfo?.documentNumber?.trim() ?: ""
```

If `mrzInfo` is null, `documentNum` becomes `""`. There's no way to distinguish:
- "Extraction worked, field was empty" vs
- "Extraction failed, mrzInfo is null" vs
- "Field parsing failed"

---

## What Needs to Be Done

To actually fix this, we need to:

1. **Add diagnostic logging at EVERY step**:
   - Is dg1Stream null?
   - Does DG1File constructor throw exception?
   - Is mrzInfo null?
   - If mrzInfo exists, do individual fields have values?

2. **Add fallback data or error messages**:
   - If extraction fails, return specific error message (not just empty fields)
   - Show which step failed (stream, parse, field extraction)
   - Display error on screen so user knows what went wrong

3. **Investigate JMRTD library**:
   - Verify DG1File API (does `mrzInfo` property exist?)
   - Check if stream needs to be positioned at specific offset
   - Verify EF_DG1 is correct file identifier
   - Test with JMRTD test suite if available

4. **Add manual testing**:
   - Verify passportService state after BAC (is it still open? Can send commands?)
   - Test if COM/SOD files can be read (to verify file access works at all)
   - Manually parse DG1 file to understand its structure

---

## Why This Keeps Failing

**The core issue**: We're attempting to read files from the NFC chip after BAC succeeds, but the JMRTD library's PassportService might:
- Not have established proper Secure Messaging state for file access
- Not properly handle the stream after BAC
- Have a version/API mismatch with current code
- Require additional initialization steps not implemented

**The debugging challenge**: Without seeing the actual exception messages and stream contents, we're flying blind. The code catches exceptions but doesn't log details.

---

## Next Steps Required

Before more "fixes" are attempted, we need:

1. **Enhanced diagnostic logging** to show exactly where extraction fails
2. **Actual exception details** instead of silent failures
3. **Verification that PassportService is still usable** after BAC
4. **Testing if file access works at all** with basic logging

The current approach of "add display feature, try extraction, if still empty add delay" is circular. We need to understand WHY extraction is failing first.

