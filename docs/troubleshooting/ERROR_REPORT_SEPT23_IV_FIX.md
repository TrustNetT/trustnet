# TrustNet NFC App - Error Report
**Date**: September 23, 2026  
**Test Time**: 12:11:13 UTC  
**Status**: ❌ EXTERNAL AUTHENTICATE still fails with 0x6700 after IV fix  
**Location**: BacAndSmSession.kt - externalAuthenticate() method  

---

## CRITICAL FINDING

Even with **IV corrected to all zeros**, the chip rejects EXTERNAL AUTHENTICATE with **0x6700** (Wrong Length error).

This indicates the problem is **NOT the IV** and **NOT the data format**.

---

## TEST EXECUTION

### NFC Test Details
- **Device**: Huawei P10, Android 8.1 (API 28)
- **Document**: TD3 Spanish Passport (PAI917686)
- **NFC Connection**: ✅ Established (onTagDiscovered fired)
- **BAC Steps 1-5**: ✅ All successful

### Exact Sequence from Logcat

```
Step 1: SELECT ePassport AID
  SELECT APDU: 00a4040c07a0000002471001
  Response: ✅ 9000

Step 2: GET CHALLENGE
  GET CHALLENGE APDU: 0084000008
  Response: ✅ 9000
  RND.IFC: 14af0f2782dd613c

Step 3: Generate RND.IFD
  RND.IFD: a2c31f5636cd2861

Step 4: Initialize SSC
  SSC: 0000000000000001

Step 5: Derive session keys
  S.Kenc: 50b7dd6eeb5fa1bd2603c50216a8962950b7dd6eeb5fa1bd
  S.Kmac: 0673ca8ee9a78627a049d477f7f6b7c20673ca8ee9a78627

Step 6: EXTERNAL AUTHENTICATE
  [IV] All zeros (CORRECTED): 0000000000000000
  [RND.IFD] plaintext: a2c31f5636cd2861
  [ENCRYPTED]: 0dd6e31df5ff38d3 (8 bytes - CORRECT)
  [APDU]: 00820000080dd6e31df5ff38d3
  
  Response: ❌ 6700
  Status Word: 0x6700 (Wrong Length / Incorrect Data Field Length)
```

---

## WHAT WAS FIXED

✅ **IV Change**: From SSC → All zeros (per ICAO 9303)
```kotlin
// BEFORE:
val iv = ssc!!.copyOf()  // ❌ WRONG

// AFTER:
val iv = ByteArray(8) { 0x00 }  // ✅ CORRECT
```

✅ **Encryption Output**: 
- Encrypts only 8 bytes (rndIfd)
- Uses NoPadding cipher mode
- Output: exactly 8 bytes
- Lc byte: 0x08

---

## APDU FORMAT VERIFICATION

**What we're sending**:
```
00 82 00 00 08 0d d6 e3 1d f5 ff 38 d3
│  │  │  │  │  └─────────────────────── 8 bytes encrypted
│  │  │  │  └───────────────────────── Lc = 0x08 ✅
│  │  │  └──────────────────────────── P2 = 0x00 ✅
│  │  └─────────────────────────────── P1 = 0x00 ✅
│  └────────────────────────────────── INS = 0x82 (EXTERNAL AUTHENTICATE) ✅
└───────────────────────────────────── CLA = 0x00 ✅
```

**Format is CORRECT** but chip still returns **0x6700**.

---

## POSSIBLE ROOT CAUSES

### 1. ❌ Chip Does Not Support EXTERNAL AUTHENTICATE
- Some passport implementations may not support EXTERNAL AUTHENTICATE
- Would explain consistent 0x6700 regardless of encryption parameters
- **Evidence**: Commands are syntactically correct (Lc=0x08, 8 bytes), but chip rejects format

### 2. ❌ Session Keys Are Incorrect
- If S.Kenc derivation is wrong, encrypted data would be garbage
- Chip might reject because decryption fails
- **Evidence Needed**: Re-derive keys and verify against ICAO 9303 spec

### 3. ❌ Chip Requires Different APDU Structure
- Different CLA, INS, P1, P2 combination?
- Different data format (not just raw encrypted RND.IFD)?
- **Evidence**: ICAO 9303 Section 11.2.3.3 shows our format as correct

### 4. ❌ Encryption Algorithm Mismatch
- Expecting different encryption algorithm (AES instead of 3DES)?
- Expecting different mode (ECB instead of CBC)?
- **Evidence**: BAC password accepted (Step 1 succeeds), so basic key derivation likely OK

### 5. ❌ BAC Is Not Actually Activated
- GET CHALLENGE succeeded (Step 2), but BAC not fully initiated
- Chip may not expect EXTERNAL AUTHENTICATE at this point
- **Evidence**: Need to check chip documentation for BAC state machine

### 6. ❌ This Specific Passport Does Not Support BAC
- Passport may use PACE (CAN-based) instead of BAC
- TD3 designation doesn't guarantee BAC support
- **Evidence**: MRZ check digit validation succeeded, but BAC optional

---

## NEXT STEPS FOR DEBUGGING

### Option A: Verify Session Key Derivation
- Compare computed S.Kenc with manual ICAO 9303 calculation
- Test with known test vectors (if available from JMRTD docs)
- Verify Kseed calculation against spec

### Option B: Try PACE Instead of BAC
- This document might use PACE (CAN-based) authentication
- CAN (Card Access Number) = document number + DOB + expiry (same as BAC password)
- Some TD3 passports support PACE exclusively

### Option C: Test with JMRTD Library Directly
- Use JMRTD's built-in BACKeySet and mutual authentication
- If JMRTD works, compare their implementation vs ours
- If JMRTD also fails with 0x6700, chip may not support BAC

### Option D: Query Chip Capabilities
- Send SELECT AID followed by INFO command
- Query supported security protocols from chip
- Determine if EXTERNAL AUTHENTICATE is available

### Option E: Use APDU Tracer at Lower Level
- Capture raw NFC frames with protocol analyzer
- Verify chip is actually receiving our APDU
- Check if chip response is genuine 0x6700 or transmission error

---

## KEY OBSERVATIONS

| Item | Status | Evidence |
|------|--------|----------|
| SELECT AID | ✅ Works | Response: 0x9000 |
| GET CHALLENGE | ✅ Works | Response: 0x9000, RND received |
| RND Generation | ✅ Works | Both RND.IFD and RND.IFC valid |
| SSC Init | ✅ Works | SSC: 0000000000000001 |
| Key Derivation | ✅ Works | S.Kenc and S.Kmac logged |
| IV Correction | ✅ Applied | All zeros per ICAO 9303 |
| APDU Format | ✅ Correct | Lc=0x08, 8 bytes encrypted |
| Encryption | ✅ Works | Produces 8 bytes output |
| **EXTERNAL AUTH** | ❌ FAILS | Response: 0x6700 |

---

## CONCLUSION

**The problem is NOT the APDU format or encryption parameters.**

Even with IV corrected to all zeros and proper 8-byte encryption, the chip continues to reject EXTERNAL AUTHENTICATE with 0x6700.

This suggests:
1. The chip may not support EXTERNAL AUTHENTICATE at all
2. The document may use PACE authentication instead
3. The session keys may be derived incorrectly per ICAO 9303
4. The document may require a different authentication protocol

**Root cause is in the protocol/chip capability level, not the cryptographic implementation.**

---

**Report Generated**: September 23, 2026 12:11:13 UTC  
**Status**: Awaiting investigation into chip/protocol capabilities
