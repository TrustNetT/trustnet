# TrustNet NFC App - Failure Analysis Report
**Date**: September 23, 2026  
**Status**: ❌ EXTERNAL AUTHENTICATE command failed with 0x6700 error  
**Location**: BacAndSmSession.kt - externalAuthenticate() method  

---

## EXECUTIVE SUMMARY

The EXTERNAL AUTHENTICATE command (ICAO 9303 BAC step 4) was being sent to the NFC chip, but the chip rejected it with **status code 0x6700 (Wrong Length / Incorrect Data Field Length)**.

This indicates the APDU format or data length does not match the chip's expectations for EXTERNAL AUTHENTICATE.

---

## FAILURE EVIDENCE

### Test Run Details
- **Date/Time**: September 22, 2026 15:51:21 UTC
- **Device**: Huawei P10, Android 8.1 (API 28)
- **Document**: TD3 Spanish Passport (PAI917686)
- **NFC Tag**: Detected successfully (onTagDiscovered fired)
- **Failure Point**: EXTERNAL AUTHENTICATE APDU transmission

### Exact APDU Sent
```
00 82 00 00 10 dc3fea8cc65fe637e3cfd3ae2eb2fdd7
│  │  │  │  │  └─ 16 bytes of encrypted data
│  │  │  │  └───── Lc = 0x10 (16 bytes)
│  │  │  └──────── P2 = 0x00
│  │  └─────────── P1 = 0x00
│  └────────────── INS = 0x82 (EXTERNAL AUTHENTICATE)
└──────────────── CLA = 0x00
```

### Exact Error Returned
```
Status Word: 0x6700
Meaning: Wrong Length / Incorrect Data Field Length
```

---

## ROOT CAUSE ANALYSIS

### The Problem: Data Length Mismatch

The code was constructing the EXTERNAL AUTHENTICATE APDU incorrectly:

**What the code did**:
```kotlin
val authData = rndIfd + ByteArray(6) { 0x00 }  // 8 + 6 = 14 bytes
val cipherEnc = Cipher.getInstance("DESede/CBC/PKCS5Padding")
cipherEnc.init(Cipher.ENCRYPT_MODE, SecretKeySpec(sKenc, ...), IvParameterSpec(iv))
val encryptedAuthData = cipherEnc.doFinal(authData)  // PKCS5Padding adds 2 bytes → 16 bytes total
```

**Result**: 
- Input: 14 bytes
- PKCS5Padding adds: 2 bytes (to align to 3DES block boundary)
- Output: 16 bytes encrypted

**APDU sent**: `00 82 00 00 10 [16 bytes]`

### Why the chip rejected it: 0x6700

According to ICAO 9303 specification:
- EXTERNAL AUTHENTICATE should send: **exactly 8 bytes** (encrypted RND.IFD)
- Chip expects Lc = 0x08, not 0x10
- Chip received 0x10 but expected 0x08
- Result: 0x6700 (length mismatch)

---

## ICAO 9303 SPECIFICATION REFERENCE

**ICAO 9303 Section 11.2.3.3 - EXTERNAL AUTHENTICATE**:

```
Command APDU:
- CLA = 0x00
- INS = 0x82 (EXTERNAL AUTHENTICATE)
- P1 = 0x00
- P2 = 0x00
- Lc = 0x08 (exactly 8 bytes)
- Data = E_Kenc(RND.IFD) where:
  - E = 3DES encryption
  - Kenc = Session encryption key
  - RND.IFD = 8 random bytes (one 3DES block)
  
Response APDU:
- Data = E_Kenc(RND.IFC) (8 bytes encrypted)
- SW = 0x9000 (success) or 0x6982/0x6A88 (authentication failed)
```

**Key Point**: RND.IFD is exactly 8 bytes, which equals one 3DES block (64 bits). 
- **No padding should be applied** (block is already full)
- **Use NoPadding cipher mode**
- **Lc must be 0x08, not 0x10**

---

## WHAT WAS WRONG IN THE CODE

**File**: BacAndSmSession.kt  
**Method**: externalAuthenticate() (lines 330-427)

**Issue 1 - Incorrect Data Construction**:
```kotlin
// ❌ WRONG:
val authData = rndIfd + ByteArray(6) { 0x00 }  // Creates 14 bytes
```
The code added 6 padding bytes, but RND.IFD alone (8 bytes) is already a full block.

**Issue 2 - Incorrect Cipher Mode**:
```kotlin
// ❌ WRONG:
val cipherEnc = Cipher.getInstance("DESede/CBC/PKCS5Padding")
```
PKCS5Padding automatically adds 2 bytes to align to block boundary, creating 16 bytes instead of 8.

**Result**: 
- Sends: Lc=0x10, 16 bytes encrypted
- Chip expects: Lc=0x08, 8 bytes encrypted
- Chip rejects: 0x6700

---

## IMPACT

- ❌ BAC mutual authentication never completes
- ❌ Session keys never validated by chip
- ❌ Chip rejects EXTERNAL AUTHENTICATE with 0x6700
- ❌ All subsequent Secure Messaging commands fail with 0x6988
- ❌ App cannot read any data from passport chip

**Overall Status**: ❌ App completely non-functional for NFC passport reading

---

## SOLUTION REQUIRED

Replace the EXTERNAL AUTHENTICATE implementation to:

1. **Remove the 6-byte padding**: Send only RND.IFD (8 bytes)
2. **Use NoPadding cipher mode**: 3DES/CBC/NoPadding (not PKCS5Padding)
3. **Set Lc = 0x08**: Not 0x10
4. **Encrypt only 8 bytes**: Not 14 or 16

**Corrected approach**:
```kotlin
val cipherEnc = Cipher.getInstance("DESede/CBC/NoPadding")  // No padding
cipherEnc.init(Cipher.ENCRYPT_MODE, SecretKeySpec(sKenc, ...), IvParameterSpec(iv))
val encryptedAuthData = cipherEnc.doFinal(rndIfd)  // rndIfd is already 8 bytes (one block)
// Result: encryptedAuthData is exactly 8 bytes

val extAuthApdu = byteArrayOf(
    0x00, 0x82.toByte(), 0x00, 0x00, 
    0x08  // Lc = 8 (not 0x10)
) + encryptedAuthData
```

---

## VERIFICATION CHECKLIST

After fix is applied, verify:
- [ ] EXTERNAL AUTHENTICATE APDU has Lc = 0x08
- [ ] Encrypted data is exactly 8 bytes (not 16)
- [ ] Cipher uses NoPadding mode
- [ ] Chip responds with 0x9000 (not 0x6700)
- [ ] Decrypted RND.IFC matches original from GET CHALLENGE
- [ ] SELECT EF.COM via SM returns 0x9000 (not 0x6988)

---

## CONCLUSION

**Root Cause**: EXTERNAL AUTHENTICATE sends 16-byte encrypted payload instead of 8-byte payload, causing chip to reject with 0x6700 due to length mismatch.

**Fix Complexity**: Low (change 3 lines of code)

**Fix Risk**: Low (affects only EXTERNAL AUTHENTICATE method, isolated from rest of SM implementation)

**Expected Outcome After Fix**: EXTERNAL AUTHENTICATE succeeds with 0x9000, BAC completes, SM commands proceed

---

**Report Generated**: September 23, 2026 14:15 UTC  
**Status**: Ready for review and approval before implementation
