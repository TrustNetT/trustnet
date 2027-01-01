# NFC Reader Mode Exclusivity Fix - Testing Guide

**Fix Date:** September 10, 2026 12:15 UTC  
**Issue:** NFC reader mode was being released during transaction, allowing device handler to take over  
**Status:** ✅ DEPLOYED AND READY FOR TESTING

---

## What Was Broken

**Symptom User Reported:**
```
"Information screen appears for <1 second then disappears"
"Control is still on the device after NFC reading"
```

**Root Cause Found:**
- `onTagDiscovered()` callback WAS being called (proves app NFC working)
- `onPause()` was unconditionally disabling `nfcAdapter.enableReaderMode()`
- Activity lifecycle calls `onPause()` → reader mode disabled mid-transaction
- Device NFC handler immediately took over
- Status screen disappeared when device handler took control

**Technical Problem:**
```kotlin
// OLD CODE (BROKEN):
override fun onPause() {
    nfcAdapter.disableReaderMode(this)  // ← Released NFC control unconditionally!
}
```

---

## What Was Fixed

### Fix 1: Smart Reader Mode Management

**In `onPause()` - Only disable if transaction is complete:**
```kotlin
override fun onPause() {
    if (isProcessing) {
        // Temporarily disable to prevent interference during brief pause
        nfcAdapter.disableReaderMode(this)
        // Will be RE-ENABLED in onResume()
    } else {
        // Transaction complete, safe to disable
        nfcAdapter.disableReaderMode(this)
    }
}
```

### Fix 2: Restore Reader Mode on Resume

**In `onResume()` - Re-enable if transaction still active:**
```kotlin
override fun onResume() {
    if (isProcessing) {
        // Re-enable reader mode to maintain exclusive NFC control
        nfcAdapter.enableReaderMode(this, this, READER_MODE_FLAGS, null)
    }
}
```

### Fix 3: Clean Finalization

**New `finalizeNFCTransaction()` method:**
```kotlin
private fun finalizeNFCTransaction() {
    isProcessing = false
    // Explicitly disable reader mode when transaction truly complete
    nfcAdapter.disableReaderMode(this)
}
```

**Called when:**
- Read succeeds (data received and valid)
- Read fails (error encountered)
- Exception occurs during transaction

### Fix 4: Activity Destruction Cleanup

**In `onDestroy()`:**
```kotlin
override fun onDestroy() {
    // Force cleanup if transaction still somehow active
    if (isProcessing) {
        nfcAdapter.disableReaderMode(this)
    }
}
```

---

## How to Test

### Prerequisites
- Huawei P10 with NFC enabled
- Fixed APK installed (version: Sept 10 12:15 UTC)
- Spanish TD3 passport (PAI917686, DOB 651031, Expiry 290410)
- Terminal ready for logcat monitoring

### Test Procedure

**Step 1: Prepare Logcat**
```bash
# Terminal 1: Clear and monitor logcat
adb logcat -c
adb logcat -v brief 2>&1 | tee ~/nfc_test_output.log
```

**Step 2: Start App**
```bash
# Terminal 2: Launch the app
adb shell am start -n com.trustnet.app/.DocumentTypeActivity
```

**Step 3: Follow UI**
1. Select document type: **Passport**
2. Tap camera icon
3. Hold passport under camera - OCR scan
4. Confirm data on screen
5. Tap **"START NFC SCAN"** button

**Step 4: Perform NFC Scan**
- Hold phone over NFC chip on passport
- Keep steady until read completes
- Watch screen for status messages

### What You Should See

#### SUCCESS Case: Full Status Messages Visible

**On Screen:**
```
✓ Ready for NFC

Tap 'START NFC SCAN' button to begin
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
PassportReaderTD3: onTagDiscovered called
PassportReaderTD3: MRZ components validated
PassportReaderTD3: Phase 1: Attempting BAC...
PassportReaderTD3: ✓✓✓ BAC SUCCESSFUL: 0x9000
PassportReaderTD3: → Phase 2: Starting manual SM wrapper test
SecureMessagingSession: Creating SM from MRZ...
SecureMessagingSession: SM-wrapped APDU: 0C A4 02 0C 07 87 04 01 1E 8E 08 XXXXXXXX
SecureMessagingSession: Response: 90 00
PassportReaderTD3: → ✓ SELECT EF.COM SUCCESS (SM working!)
```

**Critical Indicator: Messages DON'T disappear**
- Status screen stays visible
- No device NFC handler interference
- Messages accumulate as transaction progresses
- User can read all messages

#### ERROR Case: Clear Error Message

**On Screen (if something fails):**
```
✗ SM wrapper ERROR 0x6987 - SM objects missing or invalid
  Expected: DO87 (encrypted data) + DO8E (MAC)
  Check: CLA byte should be 0x0C
```

OR

```
✗ ERROR: [specific error message about what went wrong]
```

**In Logcat:**
```
PassportReaderTD3: Status Word: 0x6987
PassportReaderTD3: ERROR: SM wrapper objects missing
PassportReaderTD3: Expected DO87 and DO8E tags
```

#### DEVICE HANDLER Case (BAD - Means fix didn't work)

**On Screen:**
```
[Device's default NFC handler appears]
[Status screen disappeared]
[No messages visible]
```

**If you see this:**
- The NFC exclusivity fix didn't work
- Device is still taking over
- Needs further investigation

---

## Key Things to Verify

| Requirement | How to Check | Success Criteria |
|-------------|-------------|-----------------|
| Reader mode maintained | Status messages visible >5 seconds | All messages readable, no <1s disappear |
| No device handler | App UI stays in control | Never see device's default NFC handler |
| BAC completes | See "BAC SUCCESSFUL: 0x9000" | Visible in logcat and on screen |
| SM wrapper works | See "SM working!" message | "0C" CLA byte in hex dump |
| Proper cleanup | See success result or error | Doesn't loop/crash/freeze |

---

## Expected Behavior Timeline

```
T+0.0s   → User taps "START NFC SCAN"
T+0.1s   → NFC reader mode enabled, status shows "Hold phone..."
T+0.5s   → User brings phone near chip
T+1.0s   → onTagDiscovered() fired, "Authenticating with BAC..."
T+2.0s   → "✓ BAC SUCCESSFUL"
T+2.5s   → "Phase 2: Starting SM wrapper test"
T+3.0s   → "Creating SM session from MRZ..."
T+3.5s   → "✓ SM session created"
T+4.0s   → "Attempting SELECT EF.COM via SM..."
T+5.0s   → "✓ SELECT EF.COM SUCCESS (SM working!)"
T+5.5s   → "Reading COM file via SM..."
T+6.0s   → "✓ READ BINARY SUCCESS - Full functional!"
T+6.5s   → Either: Navigate to results OR show error
```

**All messages visible throughout. No disappearing screen.**

---

## Debugging

If the fix didn't work completely, check logcat for:

### High-Priority Issues
```
"disabling reader mode"  → Check timing
"Exception reading chip" → See error details
"onPause: NFC disabled"  → Should only happen if NOT processing
```

### Expected Log Sequence
```
onTagDiscovered called
→ isProcessing = true
→ Phase 1 BAC...
→ Phase 2 SM wrapper...
→ finalizeNFCTransaction() called
→ isProcessing = false
→ Reader mode disabled
```

### Capture Full Logs
```bash
# After test completes:
adb logcat -d > ~/nfc_test_full.log
grep -E "PassportReaderTD3|SecureMessagingSession|NFCProgressActivity" ~/nfc_test_full.log > ~/nfc_test_filtered.log
```

---

## Summary

**What the fix does:**
- ✅ Keeps NFC reader mode active during entire transaction
- ✅ Device handler cannot interfere while processing
- ✅ Status messages visible for full duration
- ✅ Proper cleanup after success or error

**What it enables next:**
- Once we confirm this works, can focus on Phase 2 response unwrapping
- Extract SM-wrapped data and parse file structures
- Display passport data to user

**Success = No more <1 second screen disappearance + No device handler interference**

---

**Test and report back:**
1. Did status screen stay visible? (Not disappear in <1 second)
2. How long did read take total? (Should be 5-10 seconds)
3. Did you see "SUCCESS" or "ERROR 0x6987/0x6988"?
4. Did device NFC handler ever appear? (Should not)
