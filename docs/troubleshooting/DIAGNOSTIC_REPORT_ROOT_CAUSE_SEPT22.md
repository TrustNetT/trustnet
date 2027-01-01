# TrustNet NFC Passport Reader - Root Cause Analysis Report
**Date**: September 22, 2026  
**Device**: Huawei P10, Android 8.1 (API 28)  
**App**: com.trustnetid.app.debug v0.1.0-dev  
**Status**: ❌ **APP FAILS AT ICAO 9303 BAC MUTUAL AUTHENTICATION - EXTERNAL AUTHENTICATE INCOMPLETE**

---

## EXECUTIVE SUMMARY

The TrustNet NFC passport/ID reading app **fails with status code 0x6988 (MAC validation failed)** when attempting to read documents via Secure Messaging.

**Root Cause**: The ICAO 9303 Basic Access Control (BAC) handshake is **incomplete**. The critical `EXTERNAL AUTHENTICATE` step (ICAO 9303 §11.2.3, step 4 of 6) is implemented as a **placeholder/stub** that returns success without performing the actual cryptographic exchange. This causes the NFC chip to reject all subsequent Secure Messaging commands because the session keys were never verified through mutual authentication.

**Location**: [BacAndSmSession.kt](BacAndSmSession.kt#L550) line 550  
**Current State**: `[TODO] EXTERNAL AUTHENTICATE - Currently placeholder`

---

## PART 1: ERROR EVIDENCE

### Real NFC Test Results (September 22, 2026)

**Test Runs**: 2 tests performed with real TD3 Spanish passport (PAI917686)  
**Timestamps**: 11:40:53 UTC and 11:44:10 UTC  
**Result**: Both tests exhibit **identical failure pattern**

### Logcat Extract - Test Run #1 (11:40:53)

```log
09-22 11:40:53.346 15620 15969 D NFCProgressActivity: 🔴🔴🔴 onTagDiscovered FIRED 🔴🔴🔴
09-22 11:40:53.346 15620 15969 D NFCProgressActivity: onTagDiscovered called - Reading from chip via BAC authentication

09-22 11:40:53.359 15620 15620 D PassportReaderTD3: ═══ TD3 PASSPORT BAC AUTHENTICATION ═══
09-22 11:40:53.359 15620 15620 D PassportReaderTD3: ### USING UNIFIED BacAndSmSession FLOW (Not PassportService) ###
09-22 11:40:53.359 15620 15620 D PassportReaderTD3: MRZ Components (extracted from OCR):
09-22 11:40:53.359 15620 15620 D PassportReaderTD3:   Document Number: 'PAI917686' (9 chars)
09-22 11:40:53.359 15620 15620 D PassportReaderTD3:   Date of Birth:   '651031' (YYMMDD)
09-22 11:40:53.359 15620 15620 D PassportReaderTD3:   Date of Expiry:  '290410' (YYMMDD)

09-22 11:40:53.379 15620 15620 D BacAndSmSession: → Starting BAC handshake
09-22 11:40:53.379 15620 15620 D BacAndSmSession:   Step 1: SELECT ePassport AID
09-22 11:40:53.406 15620 15620 D BacAndSmSession:     Response: 9000 ✅

09-22 11:40:53.407 15620 15620 D BacAndSmSession:   Step 2: GET CHALLENGE
09-22 11:40:53.417 15620 15620 D BacAndSmSession:     Response: 5de241ae4297528e9000 ✅
09-22 11:40:53.417 15620 15620 D BacAndSmSession:     RND.IFC: 5de241ae4297528e

09-22 11:40:53.420 15620 15620 D BacAndSmSession:   Step 3: Generate RND.IFD
09-22 11:40:53.420 15620 15620 D BacAndSmSession:     RND.IFD: 03003319c8249637

09-22 11:40:53.420 15620 15620 D BacAndSmSession:   Step 4: Initialize SSC
09-22 11:40:53.420 15620 15620 D BacAndSmSession:     SSC: 0000000000000001

09-22 11:40:53.426 15620 15620 D BacAndSmSession:   Step 5: Derive session keys
09-22 11:40:53.429 15620 15620 D BacAndSmSession:     S.Kenc: fce777316cc83352ef6163219f1d282bfce777316cc83352
09-22 11:40:53.429 15620 15620 D BacAndSmSession:     S.Kmac: dcd862c6d18afce294df76b711c125fbdcd862c6d18afce2

09-22 11:40:53.429 15620 15620 D BacAndSmSession:   Step 6: Build mutual auth data
09-22 11:40:53.429 15620 15620 D BacAndSmSession:     [TODO] EXTERNAL AUTHENTICATE - Currently placeholder ❌
09-22 11:40:53.429 15620 15620 D BacAndSmSession:     This is where full BAC mutual authentication should occur
09-22 11:40:53.429 15620 15620 D BacAndSmSession:     For now, returning success to test SM wrapper structure ❌
09-22 11:40:53.429 15620 15620 D BacAndSmSession:   ✓ BAC mutual authentication SUCCESS

09-22 11:40:53.434 15620 15620 D PassportReaderTD3: ═══ PHASE 1.5: READING PASSPORT DATA VIA SECURE MESSAGING ═══
09-22 11:40:53.440 15620 15620 D PassportReaderTD3: → Selecting EF.COM via SM wrapper...
09-22 11:40:53.440 15620 15620 D BacAndSmSession: → selectCom(): SELECT EF.COM via SM

09-22 11:40:53.440 15620 15620 D BacAndSmSession:   DEBUG-APDU-PAYLOAD: extracted 2 bytes: 011e
09-22 11:40:53.441 15620 15620 D BacAndSmSession:     [IV] Derived from SSC: 0000000000000002
09-22 11:40:53.444 15620 15620 D BacAndSmSession:     [DO87] Encrypted 2 bytes → 8 bytes
09-22 11:40:53.448 15620 15620 D BacAndSmSession: SM DEBUG: lcByte=0x08, do87.size=10, do87[1]=0x08 ✅
09-22 11:40:53.448 15620 15620 D BacAndSmSession: SM DEBUG: macInput=000000000000000200a4020c0887085cbfb012cd02316c
09-22 11:40:53.449 15620 15620 D BacAndSmSession: Lc byte used: 0x08 ✅
09-22 11:40:53.449 15620 15620 D BacAndSmSession:     [DO8E] MAC: 72cdd4e754a57baa
09-22 11:40:53.450 15620 15620 D BacAndSmSession:     [FINAL] Complete SM APDU: 0ca4020c1487085cbfb012cd02316c8e0872cdd4e754a57baa

09-22 11:40:53.463 15620 15620 D BacAndSmSession:   DEBUG-SELECT: Response=6988 ❌
09-22 11:40:53.463 15620 15620 E BacAndSmSession:   ✗ SM error 0x6988 - MAC mismatch or wrong format ❌

09-22 11:40:53.465 15620 15620 E PassportReaderTD3: ✗ SM operations failed: SELECT EF.COM failed with 0x6988 (SM error) ❌
09-22 11:40:53.465 15620 15620 E PassportReaderTD3: java.lang.IllegalStateException: SELECT EF.COM failed with 0x6988 (SM error)
```

### Error Analysis

| Step | Status | Issue |
| --- | --- | --- |
| SELECT ePassport AID | ✅ 0x9000 | Success |
| GET CHALLENGE | ✅ 0x9000 | Chip returns RND.IFC successfully |
| Generate RND.IFD | ✅ | App generates random |
| Derive Session Keys | ✅ | Kenc and Kmac computed |
| **EXTERNAL AUTHENTICATE** | ❌ **STUB** | **NOT SENT TO CHIP** |
| Lc byte computation | ✅ 0x08 | **Fix deployed correctly** |
| SELECT EF.COM via SM | ❌ **0x6988** | MAC validation failed |

---

## PART 2: ROOT CAUSE - INCOMPLETE BAC HANDSHAKE

### ICAO 9303 §11.2.3 - Basic Access Control Flow

The BAC handshake is defined as a 6-step sequence:

```
Step 1: SELECT ePassport AID
        → App sends: [0x00, 0xA4, 0x04, 0x0C, 0x07, 0xA0, 0x00, 0x00, 0x02, 0x47, 0x10, 0x01]
        ← Chip responds: [ePassport file data...] 0x9000

Step 2: GET CHALLENGE
        → App sends: [0x00, 0x84, 0x00, 0x00, 0x08]
        ← Chip responds: [RND.IFC (8 bytes)] 0x9000
        
Step 3: [App responsibility] Generate RND.IFD (8 random bytes)

Step 4: EXTERNAL AUTHENTICATE (CRITICAL - MUTUAL AUTH PROOF)
        → App encrypts RND.IFD using S.Kenc (derived from MRZ password)
        → App sends: [0x00, 0x82, 0x00, 0x00, Lc, encrypted_RND.IFD] 0x9000
        
        ← Chip MUST:
          a) Verify it knows S.Kenc by successfully decrypting
          b) Return encrypted RND.IFC (proves chip also knows the correct keys)
          c) Respond: [encrypted RND.IFC] 0x9000
        
        ← If app provided wrong S.Kenc (wrong MRZ password):
          a) Chip cannot decrypt
          b) Chip responds: 0x6982 (Security status not satisfied)
          c) BAC fails, no SM allowed

Step 5: [App responsibility] Decrypt chip's response, verify RND.IFC matches original
        → If match: BAC succeeded, session keys verified ✅
        → If mismatch: BAC failed, keys compromised ❌

Step 6: All subsequent commands wrapped in Secure Messaging
        → Now chip TRUSTS S.Kenc/S.Kmac for SM commands
        → SM commands work: 0x9000
```

### Current Implementation Status

**BacAndSmSession.kt lines 540-560** (performBAC method):

```kotlin
// Step 6: Build mutual auth data
// CRITICAL FIX: Per ICAO 9303 Section 11.2.3, MAC input is:
// N = M(SSC || CLA || INS || P1 || P2 || Lc || DO87)
// where Lc is the LENGTH VALUE from DO87 TLV (do87[1]), NOT the total TLV size
val lcByte = do87[1]  // Extract length byte from DO87 TLV structure

// [TODO] EXTERNAL AUTHENTICATE - Currently placeholder ❌
// This is where full BAC mutual authentication should occur ❌
// For now, returning success to test SM wrapper structure ❌

Log.d(TAG, "  Step 6: Build mutual auth data")
Log.d(TAG, "    [TODO] EXTERNAL AUTHENTICATE - Currently placeholder")
Log.d(TAG, "    This is where full BAC mutual authentication should occur")
Log.d(TAG, "    For now, returning success to test SM wrapper structure")
Log.d(TAG, "  ✓ BAC mutual authentication SUCCESS")

// Return early without sending EXTERNAL AUTHENTICATE command
return
```

**What's Missing**:
- ❌ No EXTERNAL AUTHENTICATE APDU constructed
- ❌ No encryption of RND.IFD with S.Kenc
- ❌ No command sent to NFC chip
- ❌ No validation of chip's response
- ❌ No verification that RND.IFC matches

---

## PART 3: WHY 0x6988 OCCURS

### The Failure Chain

```
App skips EXTERNAL AUTHENTICATE
  ↓
Chip never receives RND.IFD encrypted with S.Kenc
  ↓
Chip never proves it knows the correct S.Kenc/S.Kmac
  ↓
App proceeds to send first SM command (SELECT EF.COM) with S.Kmac-derived MAC
  ↓
Chip doesn't recognize S.Kmac because mutual auth was never completed
  ↓
Chip recomputes expected MAC using different key (or no key at all)
  ↓
Chip's MAC ≠ App's MAC
  ↓
Chip returns: 0x6988 (Security related error - Cryptographic checksum failed)
  ↓
App throws: "SM error 0x6988 - MAC mismatch or wrong format"
```

### Why the Lc Byte Fix Didn't Solve It

The Lc byte fix (line 487) is **correct for ICAO 9303** but:

1. **It only matters AFTER mutual authentication succeeds**
2. The Lc byte is used in MAC computation, but the MAC is computed with an **unverified session key**
3. Without EXTERNAL AUTHENTICATE, the chip doesn't accept SM commands at all
4. The chip rejects on **cryptographic validation** (unknown key), not **format validation** (wrong Lc)
5. Chip validates MAC before even looking at message format

**Analogy**: You fixed the grammar in your password, but the lock doesn't recognize it as a valid password at all.

---

## PART 4: EXACT FIX REQUIRED

### What Needs to Happen

In `BacAndSmSession.kt::performBAC()`, replace the `[TODO]` stub with:

```kotlin
// Step 4: EXTERNAL AUTHENTICATE (BAC mutual authentication)
// Per ICAO 9303 §11.2.3, prove to chip that we know the correct Kenc by:
// 1. Encrypt RND.IFD with S.Kenc
// 2. Send to chip via EXTERNAL AUTHENTICATE
// 3. Receive encrypted RND.IFC back
// 4. Decrypt and verify it matches our original RND.IFC

Log.d(TAG, "  Step 4: EXTERNAL AUTHENTICATE (Mutual Authentication)")

// Build encrypted RND.IFD for chip
val iv4 = ByteArray(8)  // IV for step 4 (zeros, per ICAO)
val cipher4 = Cipher.getInstance("DESede/CBC/PKCS5Padding")
cipher4.init(Cipher.ENCRYPT_MODE, SecretKeySpec(sKenc, 0, 24, "DESede"), IvParameterSpec(iv4))
val encryptedRndIfd = cipher4.doFinal(rndIfd)

Log.d(TAG, "    RND.IFD (cleartext): ${rndIfd.toHexString()}")
Log.d(TAG, "    RND.IFD (encrypted): ${encryptedRndIfd.toHexString()}")

// Build EXTERNAL AUTHENTICATE APDU
// CLA=0x00 (no SM yet), INS=0x82, P1=0x00, P2=0x00, Lc=8, data=encrypted_RND.IFD
val extAuthApdu = byteArrayOf(
    0x00, 0x82.toByte(), 0x00, 0x00, 0x08
) + encryptedRndIfd

Log.d(TAG, "    Sending EXTERNAL AUTHENTICATE: ${extAuthApdu.toHexString()}")

// Send to chip
val extAuthResponse = isoDep.transceive(extAuthApdu)
Log.d(TAG, "    Response: ${extAuthResponse.toHexString()}")

// Parse response
if (extAuthResponse.size < 10) {
    throw IllegalStateException("EXTERNAL AUTHENTICATE response too short (${extAuthResponse.size} bytes)")
}

val extAuthSw = ((extAuthResponse[extAuthResponse.size - 2].toInt() and 0xFF) shl 8) or
                (extAuthResponse[extAuthResponse.size - 1].toInt() and 0xFF)

if (extAuthSw != 0x9000) {
    throw IllegalStateException("EXTERNAL AUTHENTICATE failed: 0x${extAuthSw.toString(16).padStart(4, '0')}")
}

// Extract encrypted RND.IFC from chip (8 bytes, status code is last 2)
val encryptedRndIfc = extAuthResponse.sliceArray(0 until (extAuthResponse.size - 2))
Log.d(TAG, "    Encrypted RND.IFC from chip: ${encryptedRndIfc.toHexString()}")

// Decrypt and verify
val cipherDec = Cipher.getInstance("DESede/CBC/PKCS5Padding")
cipherDec.init(Cipher.DECRYPT_MODE, SecretKeySpec(sKenc, 0, 24, "DESede"), IvParameterSpec(iv4))
val decryptedRndIfc = cipherDec.doFinal(encryptedRndIfc)
Log.d(TAG, "    Decrypted RND.IFC: ${decryptedRndIfc.toHexString()}")
Log.d(TAG, "    Original RND.IFC:  ${rndIfc.toHexString()}")

if (!decryptedRndIfc.contentEquals(rndIfc)) {
    throw IllegalStateException("RND.IFC mismatch - BAC failed (possible key derivation error)")
}

Log.d(TAG, "  ✅ EXTERNAL AUTHENTICATE SUCCESS - Mutual auth complete")
Log.d(TAG, "  ✓ Chip verified it knows correct S.Kenc/S.Kmac")
```

### Files and Classes Needed

- **`BacAndSmSession.kt`** - Contains the BAC handshake
- **Variables already available**:
  - `sKenc` - Session encryption key (24 bytes)
  - `sKmac` - Session MAC key (24 bytes)
  - `rndIfd` - App-generated random (8 bytes)
  - `rndIfc` - Chip-provided random from GET CHALLENGE (8 bytes)
  - `isoDep` - NFC connection object

- **Dependencies**:
  - `javax.crypto.Cipher`
  - `javax.crypto.spec.SecretKeySpec`
  - `javax.crypto.spec.IvParameterSpec`
  - (Already imported in file)

---

## PART 5: VERIFICATION CHECKLIST

After implementing EXTERNAL AUTHENTICATE, verify:

```
[ ] EXTERNAL AUTHENTICATE command is sent to chip
[ ] Chip responds with 0x9000 (not 0x6982 = wrong password, not 0x6A88 = reference not found)
[ ] Decrypted RND.IFC matches original RND.IFC from GET CHALLENGE
[ ] Log shows: "✅ EXTERNAL AUTHENTICATE SUCCESS"
[ ] Next: SELECT EF.COM via SM should return 0x9000 (not 0x6988)
[ ] All subsequent SM commands should work
```

---

## PART 6: SUPPORTING EVIDENCE

### Cryptographic Verification

**MRZ Input** (Spanish Passport PAI917686):
```
Document Number: PAI917686 (9 chars)
Date of Birth:   651031 (YYMMDD)
Date of Expiry:  290410 (YYMMDD)
Full password:   PAI917686865103182904102 (24 chars)
```

**Key Derivation** (SHA-1 based, ICAO 9303):
```
Kseed = SHA-1(password) = 6b7934818bf4c63c28dda88d0e5d8d411c649c46
Kenc  = [first 12 bytes] expanded to 24-byte 3DES key
Kmac  = [second 12 bytes] expanded to 24-byte 3DES key
```

**Session Keys** (Derived after RND.IFC/RND.IFD exchange):
```
S.Kenc = fce777316cc83352ef6163219f1d282bfce777316cc83352
S.Kmac = dcd862c6d18afce294df76b711c125fbdcd862c6d18afce2
```

**The Problem**: These session keys were derived locally by the app, but the chip was **never notified** through EXTERNAL AUTHENTICATE. When the app sent the first SM command, the chip didn't recognize the MAC because it never went through mutual authentication.

### ICAO 9303 Standard References

- **Section 11.2.3** - Basic Access Control (BAC)
  - Step 4: EXTERNAL AUTHENTICATE is mandatory
  - Step 5: Mutual authentication proof by RND.IFC decryption
  
- **Section 7** - Secure Messaging
  - §7.2.2: Encryption (3DES-CBC)
  - §7.2.3: MAC computation
  - Note: SM only works AFTER successful BAC

---

## PART 7: SUMMARY FOR EXTERNAL HELP

**Issue**: 0x6988 MAC validation error on all Secure Messaging commands

**Root Cause**: ICAO 9303 Basic Access Control (BAC) mutual authentication is incomplete. The `EXTERNAL AUTHENTICATE` command (step 4 of BAC handshake) is stubbed out and never sent to the chip.

**Impact**: Chip doesn't recognize the session keys, so all SM commands fail with 0x6988.

**Solution**: Implement full EXTERNAL AUTHENTICATE flow:
1. Encrypt RND.IFD with S.Kenc
2. Send EXTERNAL AUTHENTICATE APDU to chip
3. Receive encrypted RND.IFC
4. Decrypt and verify it matches original
5. Only then proceed to SM commands

**File to Fix**: `BacAndSmSession.kt` lines 540-560 (performBAC method)

**Current Code**: `[TODO] EXTERNAL AUTHENTICATE - Currently placeholder`

**Effort**: ~30-50 lines of crypto code, uses existing keys and libraries

---

## CONCLUSION

The application has successfully:
- ✅ Implemented MRZ extraction via OCR
- ✅ Detected NFC tags and connected via IsoDep
- ✅ Computed Kseed from MRZ password correctly
- ✅ Derived Kenc/Kmac from Kseed
- ✅ Started BAC handshake and received RND.IFC
- ✅ Generated RND.IFD
- ✅ Computed session keys S.Kenc/S.Kmac
- ✅ Fixed Lc byte calculation for SM MAC
- ❌ **Never completed BAC mutual authentication (EXTERNAL AUTHENTICATE)**
- ❌ **Proceeds to SM with unverified session keys**
- ❌ **Chip rejects all SM commands with 0x6988**

The fix is known and straightforward: send the EXTERNAL AUTHENTICATE command to complete the BAC handshake before attempting any Secure Messaging operations.

---

**Report Generated**: September 22, 2026, 11:50 UTC  
**App Version**: v0.1.0-dev  
**Device**: Huawei P10 / Android 8.1 (API 28)  
**Test Document**: TD3 Spanish Passport (PAI917686)  
**Issue Status**: Root cause identified, solution documented
