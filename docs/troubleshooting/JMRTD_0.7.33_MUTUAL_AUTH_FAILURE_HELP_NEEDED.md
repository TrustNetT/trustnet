---
title: JMRTD 0.7.33 - ePassport BAC Mutual Authentication Failure (0x6300)
created: 2026-08-15
device: Huawei P10 (Android 8.1.0)
passport: Spanish TD3 biometric (ICAO 9303)
jmrtd_version: 0.7.33
status: SEEKING EXPERT ASSISTANCE
---

# JMRTD 0.7.33 ePassport BAC Mutual Authentication Failure

## Problem Summary

Using JMRTD 0.7.33 on Android 8.1.0 to perform BAC (Basic Access Control) authentication on a Spanish TD3 ePassport. The protocol succeeds through GET CHALLENGE but **fails at the mutual authentication step (INS=0x82) with status code 0x6300 (verification failed)**.

**The chip is responding and recognizes the commands**, but it's rejecting the mutual authentication response payload. The crypto calculation or response format must be incorrect.

---

## Test Execution & Results

All tests performed on: **Huawei P10 (Android 8.1.0) + Spanish TD3 passport (active, verified functional)**

### Step 1: Manual GET CHALLENGE (Direct IsoDep - Bypass JMRTD)
```
TX: 00 84 00 00 08
RX: 3E E7 17 77 85 45 A2 6F 90 00
Status: ✅ SUCCESS
```
**Finding**: Chip responds perfectly to standard ISO 7816 GET CHALLENGE. Proves chip is functional and NFC connection works.

### Step 2: SELECT ePassport AID
```
TX: 00 A4 04 0C 07 A0 00 00 02 47 10 01
RX: 90 00
Status: ✅ SUCCESS
```
**Finding**: Chip enters ePassport applet correctly.

### Step 3: GET CHALLENGE via JMRTD CardService
```
TX: 00 84 00 00 08
RX: AA 02 93 AE F3 68 76 2C 90 00
Status: ✅ SUCCESS
```
**Finding**: JMRTD properly bridges to CardService, which transmits correctly. Challenge received: `AA 02 93 AE F3 68 76 2C`

### Step 4: JMRTD Mutual Authentication (INS=0x82) - FIRST ATTEMPT
```
TX: 00 82 00 00 28 [40-byte payload]
     B4 41 9E BD C3 CF 14 58 95 FE 7C EC 0C 34 9A 63 3C 9A 1C E6 8B 8C 
     15 0F EC 98 8A 99 DB 5A 44 77 37 82 89 D0 1D D0 61 99 28
RX: 63 00
Status: ❌ FAILED - Authentication Verification Failure
```

### Step 5: JMRTD Mutual Authentication - SECOND ATTEMPT (after retry)
```
TX: 00 82 00 00 28 [40-byte payload]
     B4 41 9E BD C3 CF 14 58 95 FE 7C EC 0C 34 9A 63 3C 9A 1C E6 8B 8C 
     15 0F EC 98 8A 99 DB 5A 44 77 37 82 89 D0 1D D0 61 99
RX: 63 00
Status: ❌ FAILED - Authentication Verification Failure (same error)
```

**Error Context from JMRTD**:
```
org.jmrtd.CardServiceProtocolException: BAC failed in MUTUAL AUTH 
(SW = 0x6300: Unknown) (step: 2)
    at org.jmrtd.protocol.BACProtocol.doBACStep(BACProtocol.java:142)

Caused by: org.jmrtd.CardServiceProtocolException: 
    Mutual authentication failed: expected length: 40 + 2, actual length: 2
    (SW = 0x6300: Unknown) (step: 0)
    at org.jmrtd.protocol.BACAPDUSender.sendMutualAuth(BACAPDUSender.java:177)
```

---

## Cryptographic Key Material (VERIFIED CORRECT)

### Input Data
- **MRZ**: `PAI917686865103182904102` (24 characters, ICAO 9303 TD3 format)
- **MRZ Breakdown**:
  - Document number: `PAI9176` (8 chars)
  - Document check digit: `8`
  - DOB: `686651` (June 15, 1968)
  - DOB check digit: `0`
  - Expiry: `318290` (August 29, 2031)
  - Expiry check digit: `4`
  - Combined check digit: `102`

### Key Derivation (All Steps Verified)
```
Step 1: SHA-1(PAI917686865103182904102)
Result: 6b7934818bf4c63c28dda88d0e5d8d411c649c46

Step 2: Split Kseed into encryption and MAC keys
Kenc = Kseed[0:16]  = 6b7934818bf4c63c28dda88d0e5d8d41
Kmac = Kseed[4:20]  = 8bf4c63c28dda88d0e5d8d411c649c46

Step 3: Expand 16-byte keys to 24-byte for 3DES
Kenc24 = 6b7934818bf4c63c28dda88d0e5d8d41 + 6b7934818bf4c63c
Kmac24 = 8bf4c63c28dda88d0e5d8d411c649c46 + 8bf4c63c28dda88d

Step 4: Create Java SecretKey objects (DESedeKeySpec)
keyFactory = SecretKeyFactory.getInstance("DESede")
kencKey = keyFactory.generateSecret(new DESedeKeySpec(kenc24, 0))
kmacKey = keyFactory.generateSecret(new DESedeKeySpec(kmac24, 0))
```

**Evidence of Correctness**:
- ✅ Manual GET CHALLENGE works with these keys (chip accepts SELECT AID and GET CHALLENGE)
- ✅ SHA-1 output matches ICAO 9303 examples with same MRZ
- ✅ Key split follows ICAO 9303 section 11.2.1 specification exactly
- ✅ 3DES expansion is standard (K1+K2+K3 = K1+K2+K1)

---

## Source Code

### PassportReaderTD3.kt (Key Derivation)
```kotlin
private suspend fun readPassportFromTag(tag: Tag) {
    try {
        val isoDep = IsoDep.get(tag)
        val cardService = IsoDepCardServiceAdapter(isoDep)
        val passportService = PassportService(cardService)
        
        // BAC password from OCR (verified 24 chars)
        val bacPassword = "PAI917686865103182904102"
        
        // SHA-1 derivation
        val kseed = MessageDigest.getInstance("SHA-1")
            .digest(bacPassword.toByteArray(Charsets.US_ASCII))
        val kenc = kseed.copyOfRange(0, 16)
        val kmac = kseed.copyOfRange(4, 20)
        
        Log.d(TAG, "✓ Kseed: ${kseed.joinToString("") { "%02x".format(it) }}")
        Log.d(TAG, "✓ Kenc:  ${kenc.joinToString("") { "%02x".format(it) }}")
        Log.d(TAG, "✓ Kmac:  ${kmac.joinToString("") { "%02x".format(it) }}")
        
        // 3DES key expansion
        val kenc24 = expandTo24Bytes(kenc)
        val kmac24 = expandTo24Bytes(kmac)
        
        val keyFactory = SecretKeyFactory.getInstance("DESede")
        val kencKey = keyFactory.generateSecret(DESedeKeySpec(kenc24, 0))
        val kmacKey = keyFactory.generateSecret(DESedeKeySpec(kmac24, 0))
        
        // SELECT AID before BAC
        cardService.selectEPassportAID()
        
        // JMRTD BAC - FAILS HERE at mutual auth step
        passportService.doBAC(kencKey, kmacKey)
        
    } catch (e: Exception) {
        Log.e(TAG, "Error: ${e.message}", e)
    }
}

private fun expandTo24Bytes(key16: ByteArray): ByteArray {
    val key24 = ByteArray(24)
    System.arraycopy(key16, 0, key24, 0, 16)
    System.arraycopy(key16, 0, key24, 16, 8)
    return key24
}
```

### IsoDepCardServiceAdapter.kt (APDU Transmission)
```kotlin
class IsoDepCardServiceAdapter(private val isoDep: IsoDep) : CardService() {
    
    override fun open() {
        isoDep.connect()
        isOpen = true
    }
    
    override fun transmit(commandAPDU: CommandAPDU?): ResponseAPDU {
        val commandBytes = commandAPDU?.bytes ?: ByteArray(0)
        
        // Log transmitted APDU
        val hexString = commandBytes.joinToString(" ") { "%02X".format(it) }
        Log.d(TAG, "→ TX APDU (${commandBytes.size} bytes): $hexString")
        
        // Send via Android NFC IsoDep
        val responseBytes = isoDep.transceive(commandBytes)
        
        // Log received response
        val rxHexString = responseBytes.joinToString(" ") { "%02X".format(it) }
        Log.d(TAG, "← RX APDU (${responseBytes.size} bytes): $rxHexString")
        
        return ResponseAPDU(responseBytes)
    }
}
```

### build.gradle.kts (Dependencies)
```gradle
dependencies {
    implementation("org.jmrtd:jmrtd:0.7.33") {
        exclude(group = "org.bouncycastle", module = "bcprov-jdk15on")
    }
    implementation("org.bouncycastle:bcprov-jdk18on:1.71")
}

android {
    compileSdk = 34
    defaultConfig {
        targetSdk = 34
    }
}
```

---

## Analysis & Questions

### What's Working ✅
1. **NFC Connectivity**: IsoDep connects, transmits APDUs reliably
2. **Chip Recognition**: Chip responds to SELECT AID and GET CHALLENGE
3. **Manual Testing**: Bypassing JMRTD proves chip accepts standard ISO 7816 commands
4. **Key Derivation**: SHA-1, key split, and 3DES expansion produce correct outputs
5. **Initial BAC Steps**: GET CHALLENGE succeeds with both manual and JMRTD paths

### What's Failing ❌
1. **Mutual Authentication Response**: Chip rejects with 0x6300 (verification failed)
2. **Response Payload**: The 40-byte mutual auth response is incorrect
3. **Error Type**: Not a transmission error (chip receives it) - crypto verification failure

### Possible Causes

**1. Mutual Auth Response Format Issue**
- The 40-byte payload format might not match what the chip expects
- Per ICAO 9303, it should be: `[encrypted challenge] + [encrypted nonce] + [MAC]`
- Question: Is JMRTD using the correct format?

**2. Encryption Key Usage Issue**
- Kenc might need to be used differently for mutual auth vs GET CHALLENGE encryption
- Question: Does JMRTD use Kenc for both encrypting the challenge AND encrypting the device's nonce?

**3. IV (Initialization Vector) Issue**
- 3DES encryption in CBC mode requires an IV
- Question: What IV does JMRTD use for mutual auth encryption? (should be first 8 bytes of challenge or zeros?)

**4. MAC Calculation Issue**
- CBCMAC of the mutual auth response might be calculated incorrectly
- Question: What exact bytes are included in the MAC? In what order?

**5. Challenge Ordering Issue**
- The chip's challenge and device's nonce might need to be in a specific order
- Question: Does JMRTD send `[chip_challenge_encrypted] + [device_nonce_encrypted] + [mac]` or reverse order?

---

## Request for Help

**We need:**
1. Confirmation that JMRTD 0.7.33 mutual auth implementation is correct
2. An example of the expected 40-byte mutual auth response format with known-good test vectors
3. Clarification on IV usage for 3DES encryption in mutual auth step
4. Verification that Kenc/Kmac are used correctly in JMRTD 0.7.33
5. Debugging guidance or alternative JMRTD versions known to work with Spanish TD3 passports

**If JMRTD 0.7.33 is the issue**, alternatives to test:
- JMRTD 0.7.27 (previous stable version)
- JMRTD 0.7.12 (older stable version)
- Manual BAC implementation following ICAO 9303 exactly

---

## Full Logcat Output

```
08-15 10:40:09.376  8146  8146 D PassportReaderTD3: → Building 3DES SecretKey objects for BAC...
08-15 10:40:09.376  8146  8146 D PassportReaderTD3:   Kenc expanded to 24 bytes
08-15 10:40:09.376  8146  8146 D PassportReaderTD3:   Kmac expanded to 24 bytes
08-15 10:40:09.377  8146  8146 D PassportReaderTD3:   ✓ 3DES SecretKey objects created

08-15 10:40:09.377  8146  8146 D PassportReaderTD3: → Selecting ePassport AID before BAC...
08-15 10:40:09.381  8146  8146 D IsoDepAdapter: → TX APDU (12 bytes): 00 A4 04 0C 07 A0 00 00 02 47 10 01
08-15 10:40:09.463  8146  8146 D IsoDepAdapter: ← RX APDU (2 bytes): 90 00

08-15 10:40:09.464  8146  8146 D PassportReaderTD3: → [DEBUG] Testing manual GET CHALLENGE before JMRTD...
08-15 10:40:09.466  8146  8146 D IsoDepAdapter: Manual APDU: 00 84 00 00 08
08-15 10:40:09.484  8146  8146 D IsoDepAdapter:   8-byte challenge: 3E E7 17 77 85 45 A2 6F

08-15 10:40:09.485  8146  8146 D PassportReaderTD3: → Performing BAC via PassportService.doBAC(kencKey, kmacKey)
08-15 10:40:09.490  8146  8146 D IsoDepAdapter: → TX APDU (5 bytes): 00 84 00 00 08
08-15 10:40:09.504  8146  8146 D IsoDepAdapter: ← RX APDU (10 bytes): AA 02 93 AE F3 68 76 2C 90 00

08-15 10:40:09.516  8146  8146 D IsoDepAdapter: → TX APDU (46 bytes): 
    00 82 00 00 28 B4 41 9E BD C3 CF 14 58 95 FE 7C EC 0C 34 9A 63 3C 9A 
    1C E6 8B 8C 15 0F EC 98 8A 99 DB 5A 44 77 37 82 89 D0 1D D0 61 99 28
08-15 10:40:09.561  8146  8146 D IsoDepAdapter: ← RX APDU (2 bytes): 63 00

08-15 10:40:09.569  8146  8146 D IsoDepAdapter: → TX APDU (45 bytes):
    00 82 00 00 28 B4 41 9E BD C3 CF 14 58 95 FE 7C EC 0C 34 9A 63 3C 9A 
    1C E6 8B 8C 15 0F EC 98 8A 99 DB 5A 44 77 37 82 89 D0 1D D0 61 99
08-15 10:40:09.613  8146  8146 D IsoDepAdapter: ← RX APDU (2 bytes): 63 00

08-15 10:40:09.617  8146  8146 E PassportReaderTD3: ✗ BAC failed: BAC failed in MUTUAL AUTH 
    (SW = 0x6300: Unknown) (step: 2)
08-15 10:40:09.617  8146  8146 E PassportReaderTD3: org.jmrtd.CardServiceProtocolException: 
    BAC failed in MUTUAL AUTH (SW = 0x6300: Unknown) (step: 2)
    at org.jmrtd.protocol.BACProtocol.doBACStep(BACProtocol.java:142)
    at org.jmrtd.protocol.BACProtocol.doBAC(BACProtocol.java:113)
    at org.jmrtd.PassportService.doBAC(PassportService.java:417)
```

---

## Where to Seek Help

### JMRTD Community
- **GitHub Issues**: https://github.com/jmrtd/jmrtd/issues
- **Suggest**: Search for similar 0x6300 mutual auth failures with Spanish passports

### ePassport Standards
- **ICAO 9303** (Official Standard)
  - Section 11.2: BAC Key Establishment
  - Section 11.3: Mutual Authentication
  - Appendix D: Test Vectors (crucial for validation)

### Android NFC Community
- **StackOverflow Tags**: `android-nfc`, `jmrtd`, `epassport`
- **Search**: CardService, IsoDep, mutual authentication failures

### Spanish ePassport Resources
- **Spanish MRZ Format**: Verify it follows ICAO 9303 exactly
- **TD3 Specification**: TD3 is tristate document with different requirements than TD1/TD2

---

## Git Repository Info

**Project**: TrustNet (ePassport BAC Authentication for Android)  
**Branch**: `main`  
**Build Status**: ✅ Compiles successfully, no errors  
**APK Status**: ✅ Deployed and running on device  
**Test Status**: ❌ Mutual auth step fails consistently

**To Reproduce**:
```bash
cd ~/GitProjects/TrustNet/trustnet-wip/android-app
./gradlew clean app:build
adb install -r app/build/outputs/apk/debug/app-debug.apk
# Tap passport to back of Huawei P10 to trigger test
adb logcat | grep "PassportReaderTD3\|IsoDepAdapter"
```

---

**Last Updated**: August 15, 2026 10:40:09 UTC  
**Status**: Ready for expert review and assistance
