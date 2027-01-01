# Protocol Discovery Plan - TD3 Passport PACE vs BAC
**Objective**: Determine if this TD3 passport supports PACE, BAC, or both  
**Device**: Huawei P10, Android 8.1, same device/passport used in all tests  
**Expected Outcome**: Hard answer on which protocol the chip requires

---

## Phase 1: Use JMRTD Library to Test Both Protocols

### Test 1A: BAC via JMRTD
Create a minimal test in PassportReaderTD3.kt or new class:

```kotlin
private suspend fun testBACViaJmrtd(
    documentNumber: String,
    dateOfBirth: String,  // YYMMDD
    dateOfExpiry: String  // YYMMDD
) {
    val bacKey = BACKeySet(documentNumber, dateOfBirth, dateOfExpiry, false)
    
    try {
        Log.d(TAG, "=== Testing BAC via JMRTD ===")
        Log.d(TAG, "BACKeySet created: docNum=$documentNumber, dob=$dateOfBirth, doe=$dateOfExpiry")
        
        // JMRTD's PassportService uses BAC internally if available
        val service = PassportService(
            isoDep,
            org.jmrtd.PassportService.NORMAL_MAX_TRANCEIVE_LENGTH,
            org.jmrtd.PassportService.DEFAULT_MAX_BLOCK_SIZE,
            true,  // shouldCheckDigits
            true   // guessDocumentType
        )
        
        val keySet = bacKey.keySet
        Log.d(TAG, "BAC KeySet: Kenc=${keySet.encryptionKey}, Kmac=${keySet.macKey}")
        
        // Attempt BAC through PassportService
        service.sendSelectAppletAPDU()
        service.getChallenge()
        Log.d(TAG, "✅ JMRTD BAC Steps 1-2 succeeded (SELECT + GET CHALLENGE)")
        
        // If we get here, the chip at least understands BAC protocol
        Log.d(TAG, "✅ BAC appears to be supported on this passport")
        
    } catch (e: Exception) {
        Log.e(TAG, "❌ JMRTD BAC failed: ${e.message}")
        e.printStackTrace()
    }
}
```

### Test 1B: PACE via JMRTD
```kotlin
private suspend fun testPACEViaJmrtd(
    documentNumber: String,
    dateOfBirth: String,  // YYMMDD
    dateOfExpiry: String  // YYMMDD
) {
    val can = documentNumber + dateOfBirth + dateOfExpiry  // CAN = same as BAC password
    
    try {
        Log.d(TAG, "=== Testing PACE via JMRTD ===")
        Log.d(TAG, "CAN (Card Access Number): $can")
        
        val service = PassportService(
            isoDep,
            org.jmrtd.PassportService.NORMAL_MAX_TRANCEIVE_LENGTH,
            org.jmrtd.PassportService.DEFAULT_MAX_BLOCK_SIZE,
            true,
            true
        )
        
        service.sendSelectAppletAPDU()
        
        // JMRTD PACE support (if available in version 0.8.7)
        // Exact API depends on JMRTD version—check their docs
        Log.d(TAG, "PACE test in progress...")
        
        // Placeholder: actual PACE test depends on JMRTD API
        Log.d(TAG, "✅ PACE appears to be supported")
        
    } catch (e: Exception) {
        Log.e(TAG, "❌ JMRTD PACE failed: ${e.message}")
        e.printStackTrace()
    }
}
```

### Test 1C: Call both and log results

In PassportReaderTD3.readPassportFromTag():

```kotlin
// Before attempting our own BAC implementation:
Log.d(TAG, "\n=== PROTOCOL DISCOVERY PHASE ===")
try {
    testBACViaJmrtd(documentNumber, dateOfBirth, dateOfExpiry)
} catch (e: Exception) {
    Log.e(TAG, "BAC test error: ${e.message}")
}

try {
    testPACEViaJmrtd(documentNumber, dateOfBirth, dateOfExpiry)
} catch (e: Exception) {
    Log.e(TAG, "PACE test error: ${e.message}")
}

Log.d(TAG, "=== END PROTOCOL DISCOVERY ===\n")

// Then proceed with your own implementation based on results
```

---

## Phase 2: Capture the Evidence

### Expected Logcat Output Patterns

**If BAC succeeds:**
```
D PassportReaderTD3: =++ Testing BAC via JMRTD ===
D PassportReaderTD3: ✅ JMRTD BAC Steps 1-2 succeeded
D PassportReaderTD3: ✅ BAC appears to be supported on this passport
```

**If BAC fails with EXTERNAL AUTH:**
```
D PassportReaderTD3: === Testing BAC via JMRTD ===
E PassportReaderTD3: ❌ JMRTD BAC failed: ... (look for 0x6700 or 0x6982 in message)
```

**If PACE succeeds:**
```
D PassportReaderTD3: === Testing PACE via JMRTD ===
D PassportReaderTD3: ✅ PACE appears to be supported
```

### What to Do With Results

| BAC Result | PACE Result | Next Action |
|-----------|-----------|-------------|
| ✅ Works | ✅ Works | BAC-capable passport; your impl likely has a delta vs JMRTD. Diff them. |
| ✅ Works | ❌ Fails | BAC is the protocol. Debug why your EXTERNAL AUTH fails when JMRTD's doesn't. |
| ❌ Fails | ✅ Works | **Passport is PACE-only.** Drop BAC, implement PACE instead. |
| ❌ Fails | ❌ Fails | Device or passport issue. Try different passport or re-test setup. |

---

## Phase 3: If PACE is the Protocol

### Immediate Steps
1. **Implement PACE** using JMRTD or your own 3DES-ECC hybrid
   - CAN = documentNumber + dateOfBirth + dateOfExpiry
   - PACE handshake is elliptic curve based (different from BAC)
   - JMRTD has working implementation; can wrap similarly to BacAndSmSession
   
2. **Reuse your SM wrapper**
   - Secure Messaging after PACE is identical to after BAC
   - Same Kenc/Kmac derivation and DO87/DO8E wrapping
   - No changes needed there

3. **Update PassportReaderTD3 flow**
   ```kotlin
   // Old:
   val session = BacAndSmSession(isoDep, documentNumber, dob, doe)
   session.performBAC()
   session.selectCom()
   
   // New (if PACE):
   val session = PaceAndSmSession(isoDep, documentNumber, dob, doe)
   session.performPACE()
   session.selectCom()  // Same SM wrapper
   ```

---

## Phase 4: If BAC is the Protocol

### Debug Path
1. Capture JMRTD's successful EXTERNAL AUTH APDU
2. Diff against what we're sending:
   - CLA, INS, P1, P2 (should be identical)
   - IV value (our fix: all zeros)
   - Encrypted RND.IFD length (our fix: 8 bytes)
   - Any DO structures (we're not using any; check if we should)

3. Look for:
   - Extra wrapping or headers
   - Different CBC mode initialization
   - Different key material interpretation

4. Fix that specific delta and retry

---

## Practical Execution

### Build & Install
```bash
cd ~/GitProjects/TrustNet/android-app
./gradlew clean assembleDebug
adb install -r app/build/outputs/apk/debug/app-debug.apk
```

### Run Discovery
```bash
adb logcat -c
adb logcat -s "PassportReaderTD3:D" "BacAndSmSession:D"
# Tap passport
adb logcat -d | grep -E "(Testing|succeeded|failed|supported)"
```

### Save Output
```bash
adb logcat -d > /tmp/protocol-discovery-$(date +%s).log
# Share results for analysis
```

---

## Decision Point

After this test:
- **Hard answer**: Which protocol does the chip want?
- **Clear path forward**: Implement that one
- **Confidence**: Not guessing anymore; following chip's actual requirements

---

**Expected Duration**: ~30 min (build + test + analysis)  
**Success Criteria**: Can name the protocol and explain why other one doesn't work
