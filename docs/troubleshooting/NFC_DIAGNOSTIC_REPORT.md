# TrustNet NFC TD3 Reader - Diagnostic Report
**Date**: 2026-09-25  
**Issue**: NFC read failing with `java.io.IOException` (no message details)  
**Status**: INVESTIGATION REQUIRED

---

## 1. Error Summary

### Observed Behavior
User performs NFC scan and gets error:
```
❌ Read failed:
TD3 reader error: java.io.IOException
```

### Code Path
Error occurs in PassportReaderTD3.kt outer catch block (line ~249):
```kotlin
} catch (e: Exception) {
    val errorMsg = e.message ?: e.toString()  // message is null, so uses e.toString()
    Log.e(TAG, "Exception in TD3 reader: $errorMsg")
    Log.e(TAG, "Stack trace: $stackTrace")
    return PassportData(
        success = false,
        error = "TD3 reader error: $errorMsg"
    )
}
```

### Critical Observation
**Exception message is `null`** - This means exception.message returns null, and we fall back to exception.toString() which produces just the exception type name: "java.io.IOException"

---

## 2. Possible Failure Points (In Order of Likelihood)

### Point 1: BAC Authentication (Most Likely) ⚠️ HIGHEST PRIORITY
**Location**: Line 168 - `passportService.doBAC(bacKey)`

**Why it's likely**:
- User reported that "NFC authentication was working previously" but now broken
- IOException is common in JMRTD when BAC mutual authentication fails
- Could indicate:
  - Chip not providing proper response during BAC handshake
  - APDU communication error during authentication
  - Card reader state corrupted (needed SELECT AID before BAC)

**What we need to verify**:
- Is the SELECT ePassport AID working? (Line 126-137)
- Is the manual GET CHALLENGE test passing? (Line 141-159)
- Where exactly does doBAC throw IOException?

### Point 2: DG File Reading
**Location**: Lines 188-210 (DG1/DG11 getInputStream calls)

**Why less likely**:
- If BAC succeeded, we'd see "✓✓✓ BAC mutual authentication SUCCESS" in logs
- This wouldn't occur with IOException in outer catch block

### Point 3: IsoDep Connection
**Location**: Lines 73-76

**Why less likely**:
- IsoDep.connect() would fail immediately if chip isn't responding
- Would occur before any APDU transmission

### Point 4: CardService/PassportService Initialization
**Location**: Lines 85-91

**Why less likely**:
- These are initialization calls, unlikely to throw during normal operation

---

## 3. Missing Diagnostics

### ❌ Not Captured
- Full stack trace of the IOException
- Exact line number where IOException is thrown
- Exception message details (empty because message is null)
- Whether SELECT AID is working
- Whether manual GET CHALLENGE is working
- BAC mutual authentication state (success vs failure)

### ✅ Logging Present in Code
All logging statements are present in PassportReaderTD3.kt:
- Line 38: "NFC_TEST_MARKER_START" (would show if code reaches here)
- Line 41: "TD3 PASSPORT BAC AUTHENTICATION"  
- Line 45-48: MRZ component logging
- Line 115: "Creating BACKey" log message
- Line 147: "Selecting ePassport AID" log message
- Line 166: "Testing manual GET CHALLENGE" log message
- Line 173: "Performing BAC via PassportService.doBAC()"
- Line 182: "EXTRACTING PASSPORT DATA FROM DG FILES"
- Line 186: "Reading DG1"
- Line 200: "Reading DG11"

**Problem**: These logs are NOT appearing in logcat, suggesting the app process logs aren't being captured or the code isn't reaching the log statements.

---

## 4. What We Know

✅ **Confirmed Working**:
- App builds successfully (no Kotlin compilation errors)
- App launches and displays UI
- Document type selection works
- Camera MRZ capture works
- NFC reader mode is enabled/disabled correctly (no system hijacking dialog)
- NFCProgressActivity navigates properly

❌ **Confirmed Broken**:
- NFC read returns IOException with null message
- User says NFC authentication "was working previously"
- Error message has no details to trace root cause

❌ **Unable to Verify**:
- Is BACKey creation working?
- Is SELECT AID working?
- Is manual GET CHALLENGE working?
- Is doBAC reaching the chip?
- Which line in PassportReaderTD3 throws IOException?

---

## 5. Previous Session Context

### Initial State (Before Changes)
- NFC read returned NO DATA (silent failure)
- No error messages displayed
- iOS detection seemed to be working but data not extracted

### After Adding Error Logging
- Now we get error message: `java.io.IOException`
- But the error has no details (message is null)
- This suggests exceptions are being thrown but with empty messages

---

## 6. Investigation Strategy

### STEP 1: Enhance Exception Logging (IMMEDIATE)
Modify PassportReaderTD3 to capture full exception details:

```kotlin
} catch (e: Exception) {
    val errorMsg = e.message ?: e.javaClass.simpleName ?: "Unknown"
    val stackTrace = Log.getStackTraceString(e)
    
    // Log to understand exactly what failed
    Log.e(TAG, "❌ EXCEPTION CAUGHT")
    Log.e(TAG, "   Type: ${e.javaClass.name}")
    Log.e(TAG, "   Message: '$errorMsg'")
    Log.e(TAG, "   Cause: ${e.cause?.message ?: "none"}")
    Log.e(TAG, "   Stack trace below:")
    Log.e(TAG, stackTrace)
    
    return PassportData(
        success = false,
        error = "TD3 error: $errorMsg (${e.javaClass.simpleName})"
    )
}
```

### STEP 2: Add Checkpoint Logging
Add logs at each critical step to know where it fails:

```kotlin
Log.e(TAG, "CHECKPOINT 1: About to create IsoDep")
val isoDep = IsoDep.get(tag)
Log.e(TAG, "CHECKPOINT 2: IsoDep created, about to connect")
isoDep?.connect()
Log.e(TAG, "CHECKPOINT 3: IsoDep connected")
...
Log.e(TAG, "CHECKPOINT 4: About to call doBAC")
passportService.doBAC(bacKey)
Log.e(TAG, "CHECKPOINT 5: doBAC succeeded")
```

### STEP 3: Run Test with New Logging
1. Rebuild with enhanced logging
2. Test NFC read again
3. Capture logcat showing EXACTLY where it fails
4. Determine if it's BAC auth or something else

### STEP 4: Root Cause Analysis
Once we know which checkpoint fails:
- If CHECKPOINT 1-2: IsoDep connectivity issue
- If CHECKPOINT 3: Connection established but chip not responding
- If CHECKPOINT 4: Something between connection and BAC
- If CHECKPOINT 5 fails: BAC authentication specifically broken

---

## 7. Hypotheses

### Hypothesis A: BAC Authentication Broken (MOST LIKELY)
**Evidence**:
- User said "NFC authentication was working previously"
- Now we get IOException during read (typically from BAC mutual auth failure)
- Could be caused by:
  - Change in chip state between tests
  - JMRTD version issue
  - Card reader state corruption
  - Incorrect MRZ component extraction
  - Incorrect BACKey usage

**Test**: Add logging at CHECKPOINT 4/5 to confirm doBAC is the failure point

### Hypothesis B: IsoDep Connection Issue
**Evidence**:
- Could occur if chip isn't responding to NFC field
- Could occur if wrong NFC protocol version

**Test**: Add logging at CHECKPOINT 2 to see if IsoDep.connect() succeeds

### Hypothesis C: SelectAID Not Working
**Evidence**:
- JMRTD recommends SELECT AID before BAC
- If SELECT fails silently, BAC might fail
- Current code only logs warnings for SELECT AID failure

**Test**: Check if SELECT AID status is 0x9000, and if not, handle it explicitly

---

## 8. Next Steps (ORDERED)

1. **✅ DONE**: Build successful, app launches
2. **✅ DONE**: Verify logging code is present  
3. **⏳ TODO**: Enhance exception logging with full stack trace and exception type
4. **⏳ TODO**: Add CHECKPOINT logs at each critical step
5. **⏳ TODO**: Rebuild and test NFC read again
6. **⏳ TODO**: Capture logcat during test to see which checkpoint fails
7. **⏳ TODO**: Root cause analysis based on failure point
8. **⏳ TODO**: Fix root cause (varies based on failure point)

---

## 9. Required Information From Next Test

When NFC read fails, we MUST capture:
1. **All PassportReaderTD3 log lines** (from "NFC_TEST_MARKER_START" to "Exception in TD3 reader")
2. **Which CHECKPOINT fails** (this tells us exactly where to look)
3. **Full exception type and message** (not just "IOException")
4. **Stack trace** (shows which JMRTD method threw the error)
5. **SELECT AID status code** (0x9000 vs other value)
6. **Manual GET CHALLENGE result** (success vs failure)

---

## 10. Code Sections Needing Enhancement

### Current Problem Location
File: `app/src/main/java/com/trustnetid/nfc/PassportReaderTD3.kt`  
Lines: 238-250 (outer catch block)

### What Needs to Change
```kotlin
// CURRENT (line 238-250):
} catch (e: Exception) {
    val errorMsg = e.message ?: e.toString()  // ← LOSES INFO: e.toString() just gives class name
    val stackTrace = Log.getStackTraceString(e)
    Log.e(TAG, "Exception in TD3 reader: $errorMsg")
    Log.e(TAG, "Stack trace: $stackTrace")
    return PassportData(
        success = false,
        error = "TD3 reader error: $errorMsg"
    )
}

// SHOULD BE:
} catch (e: Exception) {
    val errorMsg = e.message ?: "null message"  // Keep track of null
    val exceptionType = e.javaClass.simpleName
    val stackTrace = Log.getStackTraceString(e)
    
    // CRITICAL: Log exact exception details
    Log.e(TAG, "❌ ❌ ❌ EXCEPTION CAUGHT ❌ ❌ ❌")
    Log.e(TAG, "Exception type: $exceptionType")
    Log.e(TAG, "Message: '$errorMsg'")
    Log.e(TAG, "Cause: ${e.cause}")
    Log.e(TAG, "Full trace:")
    stackTrace.split("\n").forEach { line ->
        Log.e(TAG, "  $line")
    }
    
    return PassportData(
        success = false,
        error = "TD3 error: $exceptionType: $errorMsg"
    )
}
```

---

## Summary

**Current Status**: Detailed error information not being captured  
**Impact**: Cannot determine if issue is:
- BAC authentication failure
- Connection failure  
- Chip state corruption
- Card reader issue
- Key derivation error

**Next Action**: Enhance exception logging and add checkpoints, rebuild, test, and analyze detailed logs to identify exact failure point.

**Estimated Time to Root Cause**: ~15-20 minutes once logs are properly captured
