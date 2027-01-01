# TrustNet Phase 2 Diagnostic Report
**Date**: September 6, 2026  
**Issue**: Phase 2 manual Secure Messaging implementation not showing output  
**Status**: ROOT CAUSE IDENTIFIED ✓  
**Severity**: CRITICAL - SM wrapper not producing valid ICAO 9303 APDUs

---

## Executive Summary

Phase 1 BAC (Basic Access Control) via JMRTD **SUCCEEDS** → Phase 2 manual SM (Secure Messaging) **FAILS with 0x6987 (SM DATA OBJECTS MISSING)** → App shows "success" with empty data.

**Root Cause**: Manual Secure Messaging APDU wrapper is not properly encrypting and MAC-ing commands per ICAO 9303 specification. Passport chip rejects unencrypted file selection request after BAC, expecting SM-wrapped APDUs.

---

## Detailed Analysis

### Phase 1: BAC Authentication (WORKING ✓)

**Test Date**: 2026-09-04 09:55:07  
**MRZ Data**:
- Document Number: `PAI917686`
- DOB: `651031` (YYMMDD)
- Expiry: `290410` (YYMMDD)
- Full password: `PAI917686865103182904102` (24 chars)

**Log Evidence**:
```
09-04 09:55:07.186 24104 D IsoDepAdapter: ✓ Manual GET CHALLENGE SUCCESS - chip responds correctly
09-04 09:55:07.268 24104 D PassportReaderTD3: ✓✓✓ BAC mutual authentication SUCCESS
```

**Status Word**: `0x9000` (success)  
**Details**:
- Manual GET CHALLENGE (0x00 84 00 00 08): Returns 8-byte random ✓
- JMRTD's PassportService.doBAC(bacKey): Completes mutual auth ✓
- Chip is responsive and properly configured ✓
- Key derivation (Kenc/Kmac) completed successfully ✓

---

### Phase 2: Manual Secure Messaging (FAILING ✗)

**Attempted Operation**: SELECT EF.COM (file 0x011E)  
**Plain APDU**: `00 A4 02 0C 02 01 1E`

**Log Evidence**:
```
09-04 09:55:07.270 24104 D IsoDepAdapter: → TX APDU (7 bytes): 00 A4 02 0C 02 01 1E
09-04 09:55:07.283 24104 D IsoDepAdapter: ← RX APDU (2 bytes): 69 87
09-04 09:55:07.283 24104 D IsoDepAdapter:   Status Word: 0x6987
09-04 09:55:07.291 24104 D PassportReaderTD3:   ✗ COM read failed: CAPDU = 00A4020C02011E, RAPDU = 6987
```

**Status Word**: `0x6987` (EXPECTED SM DATA OBJECTS MISSING)

**Critical Issue**: APDU being sent is **PLAIN (UNENCRYPTED)**, not SM-wrapped!

Expected SM-wrapped format:
```
CLA: 0x0C (SM enabled, CLA modified from 0x00)
INS: 0xA4
P1:  0x02
P2:  0x0C
Lc:  0x?? (includes DO87 + DO8E length)
DO87: [0x87 | LENGTH | ENCRYPTED_DATA]
DO8E: [0x8E | 0x08 | MAC_VALUE[0:8]]
```

What we're sending: Plain `00 A4 02 0C 02 01 1E` (unencrypted)  
What chip expects: SM-wrapped with encryption + MAC

---

## Code Analysis

### SecureMessagingSession Implementation Status

**File**: `~/GitProjects/TrustNet/trustnet-wip/android-app/app/src/main/java/com/trustnet/nfc/SecureMessagingSession.kt`  
**Status**: COMPILED but NOT FUNCTIONAL

**Current Issues**:

1. **selectCom() Method Not Wrapping**
   ```kotlin
   fun selectCom(): ByteArray {
       val selectAPDU = byteArrayOf(0x00, 0xA4, 0x02, 0x0C, 0x02, 0x01, 0x1E)
       Log.d(TAG, "SELECT EF.COM APDU (plain): ${selectAPDU.toHexString()}")
       return isoDep.transceive(selectAPDU)  // ← SENDING PLAIN APDU!
   }
   ```
   **Problem**: `wrapInSM()` is NOT being called before `isoDep.transceive()`!

2. **Missing SM Wrapper Application**
   - Plain APDU directly sent via IsoDep
   - No encryption applied
   - No MAC computed
   - CLA not modified to 0x0C
   - No DO87 TLV created
   - No DO8E TLV created

3. **Expected Flow** (currently broken):
   ```kotlin
   val selectAPDU = byteArrayOf(0x00, 0xA4, 0x02, 0x0C, 0x02, 0x01, 0x1E)
   val wrappedAPDU = wrapInSM(selectAPDU)  // ← MISSING!
   return isoDep.transceive(wrappedAPDU)   // Should send wrapped version
   ```

---

## ICAO 9303 Secure Messaging Protocol Requirements

**Standard**: ICAO Doc 9303, Section 7 (Machine Readable Travel Documents)  
**Version**: TD3 (3-line passport format)

### After BAC Success, All File Operations MUST Be SM-Wrapped

**Step 1: Increment SSC (Send Sequence Counter)**
- Type: 64-bit counter
- Initial: `0x0000000000000001`
- Action: Increment by 1 for each APDU

**Step 2: Build DO87 (Encrypted Data)**
- Tag: `0x87`
- Content: 3DES-CBC encrypted APDU body
- Key: `Kenc` (24-byte derived from BAC password)
- IV: `SSC` (8 bytes directly as IV)
- Padding: PKCS#5 to 8-byte boundary

**Step 3: Build DO8E (MAC Data)**
- Tag: `0x8E`
- Length: Always `0x08`
- Content: First 8 bytes of 3DES-CBC(CLA|INS|P1|P2|DO87, Kmac, IV=SSC)
- Key: `Kmac` (24-byte derived from BAC password)

**Step 4: Modify CLA**
- Original: `0x00`
- Modified: `0x0C` (binary: `0000 1100`, sets SM + chaining bits)

**Step 5: Assemble Final APDU**
```
HEADER: 0x0C [INS] [P1] [P2]
LENGTH: Variable (includes DO87 + DO8E)
DATA:   [DO87][DO8E]
```

### What Happens Without SM Wrapping

**Chip State After BAC**: 
- Expecting all file operations to use SM
- Kenc/Kmac established in both chip and reader
- SSC counter initialized in both
- Any plain APDU → rejected with 0x6987

**Plain SELECT Response**: `6987` (EXPECTED SM DATA OBJECTS MISSING)  
**Translation**: "You did BAC, now you must use SM. This plain APDU is invalid."

---

## Key Derivation Verification

**JMRTD's BAC Key Derivation** (verified working):
```
Input:  PAI917686 + 8 + 651031 + 3 + 290410 + 2 = PAI917686865103182904102
SHA-1:  [20 bytes] → Kseed
Kenc:   Kseed[0:16] → Expand to 24-byte 3DES key (A+B+A pattern)
Kmac:   Kseed[4:20] → Expand to 24-byte 3DES key (same pattern)
```

**Manual Derivation in SecureMessagingSession.kt** (claimed identical):
```kotlin
fun createFromMrz(...) {
    val bacPassword = documentNumber + docNumberCheckDigit + 
                      dateOfBirth + dobCheckDigit + 
                      dateOfExpiry + expiryCheckDigit
    val kseed = MessageDigest.getInstance("SHA-1").digest(bacPassword.toByteArray())
    // ... key expansion logic ...
}
```

**Assumption**: Both derive identical Kenc/Kmac  
**Reality**: If key derivation failed, MAC would also fail, triggering 0x6988 (EXPECTED SM DATA OBJECTS INCORRECT)  
**Observed**: 0x6987 (EXPECTED SM DATA OBJECTS MISSING) → Confirms wrapper not being applied at all

---

## Evidence Chain

1. **BAC Works** ✓
   - Manual GET CHALLENGE: 0x9000
   - JMRTD doBAC: 0x9000
   - Chip responds to encrypted commands

2. **Phase 2 SM Wrapper Fails** ✗
   - APDU sent: Plain `00 A4 02 0C 02 01 1E` (unencrypted)
   - Response: 0x6987 (expected SM objects missing)
   - Expected: SM-wrapped `0C A4 02 0C [Lc] [DO87] [DO8E]`

3. **Root Cause Identified**
   - selectCom() not calling wrapInSM()
   - Plain APDU sent directly to chip
   - wrapInSM() method exists but not integrated into selectCom()

---

## Impact Assessment

**Current State**:
- BAC Phase 1: **FUNCTIONAL** (returning 0x9000)
- SM Phase 2: **BROKEN** (returning 0x6987)
- App Output: "Success" with empty Name/Document/DOB (because no DG data read)

**User Experience**:
- NFC scan completes without error
- Activity transitions to result screen
- All fields show empty (Document: "", Names: "", DOB: "")
- User sees app "succeeded" but no data extracted

**Technical Result**:
- Cannot read EF.COM (master file listing available DGs)
- Cannot read EF.SOD (security object with hashes)
- Cannot read EF.DG1 (MRZ data)
- Cannot read EF.DG11 (personal details)

---

## Required Fixes

### Immediate (Critical)

1. **Fix selectCom() to apply SM wrapper**
   ```kotlin
   fun selectCom(): ByteArray {
       val selectAPDU = byteArrayOf(0x00, 0xA4, 0x02, 0x0C, 0x02, 0x01, 0x1E)
       val wrappedAPDU = wrapInSM(selectAPDU)  // ← ADD THIS
       Log.d(TAG, "Wrapped APDU: ${wrappedAPDU.toHexString()}")
       val response = isoDep.transceive(wrappedAPDU)
       Log.d(TAG, "Response: ${response.toHexString()}")
       return response
   }
   ```

2. **Fix readBinary() to apply SM wrapper**
   ```kotlin
   fun readBinary(offset: Int, length: Int): ByteArray {
       val readAPDU = byteArrayOf(0x00, 0xB0, ...)
       val wrappedAPDU = wrapInSM(readAPDU)  // ← ADD THIS
       return isoDep.transceive(wrappedAPDU)
   }
   ```

3. **Verify wrapInSM() actually implements all 6 steps**:
   - [ ] SSC increment
   - [ ] DO87 encryption with Kenc/Kmac
   - [ ] DO8E MAC computation
   - [ ] CLA modification to 0x0C
   - [ ] Final APDU assembly
   - [ ] Correct TLV encoding

### Secondary (Enhancement)

1. **Implement response unwrapping** (APDUs may include SM response objects)
2. **Add full DG extraction** (COM, SOD, DG1, DG11)
3. **Add error recovery** (handle 0x6988, 0x6A82, 0x6A88)
4. **Improve logging** (show wrapped APDU before transceive)

---

## Testing Plan

**Test 1**: Verify SM Wrapper Output
```
Expected wrapped APDU:
- CLA: 0x0C (modified from 0x00)
- DO87: [0x87][LENGTH][ENCRYPTED_DATA]
- DO8E: [0x8E][0x08][8_BYTE_MAC]
```

**Test 2**: Scan Passport After Fix
```
Expected responses:
- SELECT EF.COM: 0x9000 (instead of current 0x6987)
- READ BINARY: 0x9000 with COM file data
- Subsequent: EF.SOD, EF.DG1, EF.DG11
```

**Test 3**: Verify Data Extraction
```
App should show:
- Names: [extracted from DG11 or DG1]
- Document: [passport number from DG1]
- DOB: [from MRZ]
```

---

## Files Involved

| File | Status | Issue |
|------|--------|-------|
| `SecureMessagingSession.kt` | Compiled | selectCom()/readBinary() not using wrapInSM() |
| `PassportReaderTD3.kt` | Compiled | Phase 2 code present but calling non-wrapping methods |
| `IsoDepCardServiceAdapter.kt` | OK | Correctly transmits APDUs via IsoDep |
| `2026-09-06_ICAO_9303_SM_REFERENCE.md` | Reference | Specification guide (correct) |

---

## Conclusion

**Problem**: Phase 2 manual SM implementation exists in code but selectCom()/readBinary() are sending **PLAIN APDUs** instead of **SM-WRAPPED APDUs**.

**Evidence**: 
- Log shows plain `00 A4 02 0C 02 01 1E` being sent
- Chip responds `6987` (SM objects expected but missing)
- wrapInSM() method exists but not being called

**Fix**: Add `wrapInSM()` call in selectCom() and readBinary() methods before `isoDep.transceive()`.

**Expected Outcome After Fix**:
- SM-wrapped APDU sent
- Chip responds with 0x9000
- File data returned
- App populates Name/Document/DOB fields

---

**Generated**: 2026-09-06  
**Log Source**: adb logcat from 2026-09-04 09:55:07 NFC scan session  
**Status**: Ready for remediation
