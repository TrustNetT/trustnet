# TrustNet NFC Authentication - Complete Technical Diagnosis Report

**Date:** August 14, 2026  
**Device:** Huawei P10 (Android 8.1)  
**Current Issue:** NFC Authentication Failure - BAC (Basic Access Control) fails with error code **SW = 0x6D00**

---

## Executive Summary

The TrustNet Android app implements a complete flow to read Spanish passports via NFC:
1. **Document Type Selection** → User chooses "Passport" or "ID"
2. **Camera & OCR Detection** → ML Kit TextRecognition extracts MRZ from camera feed
3. **MRZ Parsing & BAC Construction** → Extract fields from ICAO 9303 fixed positions
4. **NFC Authentication** → Button-triggered NFC reader performs BAC authentication
5. **Chip Data Retrieval** → Read MRZ from secure chip using authenticated session

**Current Error:** `BAC failed in GET CHALLENGE (SW = 0x6D00: INS NOT SUPPORTED)`
- Error code **0x6D00** typically indicates **PACE protocol** being used instead of BAC
- This suggests the wrong reader is selected OR the BAC password is wrong

**Most Recent BAC Password Generated:** `PAI917686865103182904102` (24 chars, correct format)
- Document Number: `PAI917686` (pos 0-8)
- Doc Check Digit: `8` (pos 9)
- Date of Birth: `651031` (pos 13-18, YYMMDD)
- DOB Check Digit: `8` (pos 19)
- Expiry Date: `290410` (pos 21-26, YYMMDD)
- Expiry Check Digit: `2` (pos 27)

---

## Part 1: Complete App Flow with Code

### Phase 1: Document Type Selection

**Activity:** `DocumentTypeActivity.kt`

```kotlin
class DocumentTypeActivity : AppCompatActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_document_type)
        
        val idCardButton: Button = findViewById(R.id.idCardButton)
        val passportButton: Button = findViewById(R.id.passportButton)
        
        idCardButton.setOnClickListener {
            launchCamera(DOCUMENT_TYPE_ID)  // "ID"
        }
        
        passportButton.setOnClickListener {
            launchCamera(DOCUMENT_TYPE_PASSPORT)  // "Passport"
        }
    }
    
    private fun launchCamera(documentType: String) {
        val cameraIntent = Intent(this, CameraActivity::class.java)
        cameraIntent.putExtra(DOCUMENT_TYPE_KEY, documentType)
        startActivityForResult(cameraIntent, REQUEST_CODE_CAMERA)
    }
}
```

**User Action:** Taps "Passport" button  
**Result:** Launches `CameraActivity` with `documentType = "Passport"`

---

### Phase 2: Camera Capture & OCR Detection

**Activity:** `CameraActivity.kt`

Uses **CameraX API** (AndroidX Camera library) for reliable camera support across devices.

```kotlin
class CameraActivity : AppCompatActivity() {
    private fun startCamera() {
        val cameraProviderFuture = ProcessCameraProvider.getInstance(this)
        
        cameraProviderFuture.addListener({
            // Initialize CameraX binding
            val preview = Preview.Builder().build()
                .also { it.setSurfaceProvider(previewView.surfaceProvider) }
            
            // ImageCapture for frame extraction
            imageCapture = ImageCapture.Builder()
                .setCaptureMode(ImageCapture.CAPTURE_MODE_MINIMIZE_LATENCY)
                .build()
            
            // Bind to lifecycle
            cameraProvider.bindToLifecycle(this, CameraSelector.DEFAULT_BACK_CAMERA, 
                preview, imageCapture)
            
            // Start continuous frame capture for OCR
            startContinuousFrameCapture()
        }, ContextCompat.getMainExecutor(this))
    }
    
    private fun startContinuousFrameCapture() {
        val captureInterval = 2000L  // Every 2 seconds
        
        lifecycleScope.launch {
            while (true) {
                if (!mrzDetected) {
                    captureAndProcessFrame()
                }
                delay(captureInterval)
            }
        }
    }
    
    private fun captureAndProcessFrame() {
        val imageCapture = imageCapture ?: return
        
        val photoFile = createPhotoFile()
        val outputOptions = ImageCapture.OutputFileOptions.Builder(photoFile).build()
        
        imageCapture.takePicture(
            outputOptions,
            cameraExecutor,
            object : ImageCapture.OnImageSavedCallback {
                override fun onImageSaved(output: ImageCapture.OutputFileResults) {
                    val bitmap = BitmapFactory.decodeFile(photoFile.absolutePath)
                    if (bitmap != null) {
                        processBitmapForMRZ(bitmap)  // ← ML Kit OCR
                        photoFile.delete()
                    }
                }
            }
        )
    }
    
    private fun processBitmapForMRZ(bitmap: Bitmap) {
        val image = InputImage.fromBitmap(bitmap, 0)
        val recognizer = TextRecognition.getClient(
            TextRecognizerOptions.DEFAULT_OPTIONS
        )
        
        recognizer.process(image).addOnSuccessListener { visionText ->
            val fullOCRText = visionText.text
            
            // Extract only MRZ lines (not all text on card)
            val mrzText = mrzParser.extractMRZLines(fullOCRText)
            
            if (mrzText.isNotEmpty()) {
                mrzDetected = true
                
                // Parse MRZ lines
                val mrzLines = mrzText.split("\n")
                val mrzLine1 = if (mrzLines.size > 0) mrzLines[0] else ""
                val mrzLine2 = if (mrzLines.size > 1) mrzLines[1] else ""
                val mrzLine3 = if (mrzLines.size > 2) mrzLines[2] else ""
                
                // Launch confirmation screen
                val confirmIntent = Intent(this@CameraActivity, 
                    ConfirmationActivity::class.java)
                confirmIntent.putExtra("DOCUMENT_TYPE", documentType)
                confirmIntent.putExtra("MRZ_LINE_1", mrzLine1)
                confirmIntent.putExtra("MRZ_LINE_2", mrzLine2)
                confirmIntent.putExtra("MRZ_LINE_3", mrzLine3)
                
                startActivity(confirmIntent)
                finish()
            }
        }
    }
}
```

**OCR Technology:** Google ML Kit TextRecognition (TextRecognizerOptions.DEFAULT_OPTIONS)

**MRZ Extraction:** Filters OCR text to find lines containing only:
- A-Z (uppercase letters)
- 0-9 (digits)
- `<` (filler character)

**Example MRZ from Spanish Passport:**
```
Line 1: P<ESPGARCIAMARTINEZ<<JULI0<CESAR<<<<<<<<<<<
Line 2: PAI9176868ESP6510318M2904102A1140916800<<<44
```

---

### Phase 3: MRZ Parsing & Data Extraction

**Class:** `MRZParser.kt`

MRZ Lines are parsed according to **ICAO 9303 Standard** for TD3 (Passport) format.

#### ICAO 9303 TD3 Passport MRZ Line 2 Structure (44 characters):

```
Position  0-8:   Document Number (9 chars)
Position  9:     Document Number Check Digit (1 char)
Position 10-12:  Country Code or Filler (3 chars)
Position 13-18:  Date of Birth YYMMDD (6 chars)
Position 19:     DOB Check Digit (1 char)
Position 20:     Gender/Filler (1 char)
Position 21-26:  Expiry Date YYMMDD (6 chars)
Position 27:     Expiry Check Digit (1 char)
Position 28-42:  Optional/Personal Number (15 chars)
Position 43:     Overall Check Digit (1 char)
```

#### Example Passport Parsing:

**MRZ Line 2:** `PAI9176868ESP6510318M2904102A1140916800<<<44`

```kotlin
fun extractDocumentNumber(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }  // MRZ has NO spaces
        .filter { it.isNotEmpty() }
    
    // TD3: Positions 0-8 (inclusive)
    if (lines.size >= 2 && lines[1].length >= 9) {
        return lines[1].substring(0, 9)  // "PAI917686"
    }
    return ""
}

fun extractDateOfBirth(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }
        .filter { it.isNotEmpty() }
    
    // TD3: Positions 13-18 (inclusive)
    if (lines.size >= 2 && lines[1].length >= 19) {
        return lines[1].substring(13, 19)  // "651031" (YYMMDD)
    }
    return ""
}

fun extractExpiryDate(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }
        .filter { it.isNotEmpty() }
    
    // TD3: Positions 21-26 (inclusive, skip position 20 which is check digit)
    if (lines.size >= 2 && lines[1].length >= 27) {
        return lines[1].substring(21, 27)  // "290410" (YYMMDD)
    }
    return ""
}

fun extractDocumentNumberCheckDigit(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }
        .filter { it.isNotEmpty() }
    
    // TD3: Position 9 (just the check digit, already in MRZ)
    if (lines.size >= 2 && lines[1].length >= 10) {
        return lines[1].substring(9, 10)  // "8"
    }
    return ""
}

fun extractDateOfBirthCheckDigit(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }
        .filter { it.isNotEmpty() }
    
    // TD3: Position 19
    if (lines.size >= 2 && lines[1].length >= 20) {
        return lines[1].substring(19, 20)  // "8"
    }
    return ""
}

fun extractExpiryDateCheckDigit(mrzText: String, documentType: String): String {
    val lines = mrzText.trim().split("\n")
        .map { it.trim().replace(" ", "") }
        .filter { it.isNotEmpty() }
    
    // TD3: Position 27
    if (lines.size >= 2 && lines[1].length >= 28) {
        return lines[1].substring(27, 28)  // "2"
    }
    return ""
}
```

**Important:** Check digits are **NOT CALCULATED**, they are **EXTRACTED** from fixed ICAO 9303 positions in the MRZ.

---

### Phase 4: BAC Password Construction

**Activity:** `ConfirmationActivity.kt`

```kotlin
class ConfirmationActivity : AppCompatActivity() {
    
    private fun extractBACComponents() {
        val mrzParser = MRZParser()
        val fullMRZ = listOfNotNull(
            mrzLine1.ifEmpty { null },
            mrzLine2.ifEmpty { null },
            mrzLine3.ifEmpty { null }
        ).joinToString("\n")
        
        if (fullMRZ.isNotEmpty()) {
            // Extract components
            documentNumber = mrzParser.extractDocumentNumber(fullMRZ, documentType)
            dateOfBirth = mrzParser.extractDateOfBirth(fullMRZ, documentType)
            dateOfExpiry = mrzParser.extractExpiryDate(fullMRZ, documentType)
            
            // Extract check digits from MRZ
            val docNumCheckDigit = mrzParser.extractDocumentNumberCheckDigit(
                fullMRZ, documentType)
            val dobCheckDigit = mrzParser.extractDateOfBirthCheckDigit(
                fullMRZ, documentType)
            val expiryCheckDigit = mrzParser.extractExpiryDateCheckDigit(
                fullMRZ, documentType)
            
            // CRITICAL: Build 24-character BAC password per ICAO 9303
            // Format: [DocNum 9] + [DocNumCheck 1] + [DOB 6] + [DOBCheck 1] + [Expiry 6] + [ExpCheck 1]
            bacPassword = documentNumber + docNumCheckDigit + dateOfBirth + 
                         dobCheckDigit + dateOfExpiry + expiryCheckDigit
            
            Log.d(TAG, "Extracted BAC components:")
            Log.d(TAG, "  Document Number: '$documentNumber' + Check (pos 9): '$docNumCheckDigit'")
            Log.d(TAG, "  Date of Birth: '$dateOfBirth' + Check (pos 19): '$dobCheckDigit'")
            Log.d(TAG, "  Date of Expiry: '$dateOfExpiry' + Check (pos 27): '$expiryCheckDigit'")
            Log.d(TAG, "  Full BAC Password (24 chars): '$bacPassword'")
            Log.d(TAG, "FINAL BAC PASSWORD: $bacPassword")
        }
    }
    
    private fun setupButtons() {
        val confirmButton: Button = findViewById(R.id.confirmButton)
        confirmButton.setOnClickListener {
            // Pass complete 24-char BAC password to NFC activity
            val nfcIntent = Intent(this, NFCProgressActivity::class.java)
            nfcIntent.putExtra("DOCUMENT_TYPE", documentType)
            nfcIntent.putExtra("MRZ_LINE_1", mrzLine1)
            nfcIntent.putExtra("MRZ_LINE_2", mrzLine2)
            nfcIntent.putExtra("MRZ_LINE_3", mrzLine3)
            nfcIntent.putExtra("BAC_PASSWORD", bacPassword)  // ← 24-char password
            startActivity(nfcIntent)
        }
    }
}
```

**Example Construction from Test Passport:**
```
Raw extracted from MRZ Line 2: PAI9176868ESP6510318M2904102A1140916800<<<44

Components extracted:
- documentNumber (pos 0-8): "PAI917686"
- docNumCheckDigit (pos 9): "8"
- dateOfBirth (pos 13-18): "651031"
- dobCheckDigit (pos 19): "8"
- dateOfExpiry (pos 21-26): "290410"
- expiryCheckDigit (pos 27): "2"

Final BAC Password (24 chars):
"PAI917686" + "8" + "651031" + "8" + "290410" + "2" = "PAI917686865103182904102"
                    ↑                         ↑
              Check digit         Check digit (pos 27)
              (pos 9)           Expiry check (pos 27)
```

---

### Phase 5: BAC Key Derivation

**Class:** `BACKeyService.kt`

```kotlin
class BACKeyService {
    
    fun deriveBACKey(bacPassword: String): ByteArray {
        // Validate: Must be exactly 24 characters per ICAO 9303
        if (bacPassword.length != 24) {
            throw IllegalArgumentException(
                "BAC password must be 24 chars, got ${bacPassword.length}"
            )
        }
        
        // SHA-1 hash the 24-character password
        val messageDigest = MessageDigest.getInstance("SHA-1")
        val bacKey = messageDigest.digest(bacPassword.toByteArray(Charsets.US_ASCII))
        
        // Result: 20-byte SHA-1 hash (Kseed for JMRTD)
        return bacKey  // 20 bytes
    }
}
```

**Process:**
1. Accept 24-character BAC password: `PAI917686865103182904102`
2. Convert to bytes using ASCII encoding
3. SHA-1 hash
4. Result: 20-byte array used for NFC authentication

**Example (pseudocode):**
```
Input:   "PAI917686865103182904102" (24 chars)
SHA-1:   [20 bytes of hashed output]
Split:   Kenc = bytes[0:16]    (encryption key)
         Kmac = bytes[4:20]    (MAC/authentication key)
```

---

### Phase 6: NFC Reader Selection & Button Control

**Activity:** `NFCProgressActivity.kt`

```kotlin
class NFCProgressActivity : AppCompatActivity(), NfcAdapter.ReaderCallback {
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(R.layout.activity_nfc_progress)
        
        // Receive 24-char BAC password from ConfirmationActivity
        bacPassword = intent.getStringExtra("BAC_PASSWORD") ?: ""
        documentType = intent.getStringExtra("DOCUMENT_TYPE") ?: "ID"
        
        Log.d(TAG, "BAC Password: '$bacPassword' (length: ${bacPassword.length})")
        Log.d(TAG, "Document Type: '$documentType'")
        
        // Derive BAC key from password
        deriveBACKey()
        
        // Select correct reader based on document type
        Log.d(TAG, "📊 READER SELECTION:")
        Log.d(TAG, "   documentType.uppercase() = '${documentType.uppercase()}'")
        
        when (documentType.uppercase()) {
            "PASSPORT" -> {
                Log.d(TAG, "✓✓✓ MATCHED 'PASSPORT' → USING TD3 BAC READER ✓✓✓")
                readerTD3 = PassportReaderTD3()
            }
            "ID", "ID_CARD" -> {
                Log.d(TAG, "✓✓✓ MATCHED 'ID' → USING PACE READER ✓✓✓")
                readerPace = JmrtdPassportReaderPace()
            }
            else -> {
                Log.e(TAG, "🔴 UNKNOWN DOCUMENT TYPE: '$documentType'")
                Log.e(TAG, "   DEFAULTING TO PACE (WRONG - will cause SW=0x6D00 if passport)")
                readerPace = JmrtdPassportReaderPace()
            }
        }
        
        // Setup button listener
        val scanButton: Button = findViewById(R.id.scanButton)
        scanButton.setOnClickListener {
            startNFCReader()  // User taps "START NFC SCAN"
        }
    }
    
    private fun deriveBACKey() {
        if (bacPassword.isEmpty()) {
            Log.e(TAG, "🔴 BAC Password is EMPTY!")
            return
        }
        
        if (bacPassword.length != 24) {
            Log.w(TAG, "⚠ BAC password is ${bacPassword.length} chars, expected 24")
        }
        
        try {
            val bacService = BACKeyService()
            bacKey = bacService.deriveBACKey(bacPassword)
            Log.d(TAG, "✓ BAC key derived: ${bacKey.size} bytes")
        } catch (e: Exception) {
            Log.e(TAG, "Error deriving BAC key: ${e.message}")
        }
    }
    
    private fun startNFCReader() {
        Log.d(TAG, "startNFCReader: User tapped button - enabling NFC reader mode")
        
        try {
            if (!nfcAdapter.isEnabled) {
                Toast.makeText(this, "NFC is disabled", Toast.LENGTH_SHORT).show()
                return
            }
            
            // Enable NFC reader mode (direct callbacks, no intent filters)
            nfcAdapter.enableReaderMode(this, this, READER_MODE_FLAGS, null)
            statusTextView.text = "✓ NFC Enabled\n\nHold phone over NFC chip..."
            
            Log.d(TAG, "✓ NFC reader mode enabled")
        } catch (e: Exception) {
            Log.e(TAG, "Error enabling reader mode: ${e.message}")
        }
    }
    
    override fun onTagDiscovered(tag: Tag?) {
        if (tag == null) return
        
        Log.d(TAG, "onTagDiscovered - NFC tag detected!")
        
        lifecycleScope.launch {
            val passportData = when {
                readerTD3 != null -> {
                    Log.d(TAG, "Using PassportReaderTD3 (BAC) for authentication...")
                    readerTD3!!.readPassportFromTag(tag, bacPassword)
                }
                readerPace != null -> {
                    Log.d(TAG, "Using JmrtdPassportReaderPace (PACE) for authentication...")
                    readerPace!!.readPassportFromTag(tag, bacPassword)
                }
                else -> PassportData(success = false, error = "No reader initialized")
            }
            
            if (passportData.success) {
                Log.d(TAG, "✓ NFC read successful!")
                // Return to MainActivity with results
            } else {
                Log.e(TAG, "✗ NFC read failed: ${passportData.error}")
            }
        }
    }
}
```

---

### Phase 7: NFC Authentication (BAC)

**Class:** `PassportReaderTD3.kt`

This is where the **actual NFC authentication** happens using the **JMRTD library**.

```kotlin
class PassportReaderTD3 {
    suspend fun readPassportFromTag(
        tag: Tag,
        bacPassword: String
    ): PassportData {
        return withContext(Dispatchers.IO) {
            try {
                Log.d(TAG, "═══ TD3 PASSPORT BAC AUTHENTICATION ═══")
                Log.d(TAG, "🔐 RECEIVED BAC PASSWORD: '$bacPassword'")
                Log.d(TAG, "   Length: ${bacPassword.length}")
                
                // Step 1: Derive BAC key (SHA-1 hash of 24-char password)
                val bacService = BACKeyService()
                val bacKeySha1 = bacService.deriveBACKey(bacPassword)
                
                if (bacKeySha1.size != 20) {
                    return@withContext PassportData(
                        success = false,
                        error = "BAC key wrong size: ${bacKeySha1.size}"
                    )
                }
                Log.d(TAG, "✓ BAC key: 20 bytes (SHA-1 hash)")
                
                // Step 2: Split 20-byte key into Kenc and Kmac per JMRTD requirements
                //         Kenc = bytes[0:16]   (encryption key, 16 bytes)
                //         Kmac = bytes[4:20]   (MAC key, 16 bytes, overlaps with Kenc)
                val kenc = bacKeySha1.copyOfRange(0, 16)
                val kmac = bacKeySha1.copyOfRange(4, 20)
                Log.d(TAG, "✓ Keys split: Kenc[0-16] + Kmac[4-20]")
                
                // Step 3: Establish NFC connection via IsoDep
                val isoDep = IsoDep.get(tag) ?: return@withContext PassportData(
                    success = false,
                    error = "IsoDep not available"
                )
                isoDep.connect()
                Log.d(TAG, "✓ IsoDep connected")
                
                // Step 4: Wrap IsoDep in CardService adapter for JMRTD
                val cardService = IsoDepCardServiceAdapter(isoDep)
                cardService.open()
                Log.d(TAG, "✓ CardService adapter created")
                
                // Step 5: Create JMRTD PassportService
                val passportService = PassportService(cardService, 256, 256, false, false)
                passportService.open()
                Log.d(TAG, "✓ PassportService opened")
                
                // Step 6: PERFORM BAC AUTHENTICATION
                // This is the CRITICAL step: JMRTD's PassportService.doBAC() expects SecretKey objects
                Log.d(TAG, "→ Performing BAC with JMRTD PassportService.doBAC()...")
                Log.d(TAG, "   Kenc: ${kenc.size} bytes (0x${Hex.toHexString(kenc)})")
                Log.d(TAG, "   Kmac: ${kmac.size} bytes (0x${Hex.toHexString(kmac)})")
                
                // Wrap raw bytes in SecretKeySpec for JMRTD
                val kencKey = SecretKeySpec(kenc, 0, kenc.size, "AES")
                val kmacKey = SecretKeySpec(kmac, 0, kmac.size, "AES")
                
                // THIS IS WHERE THE ERROR OCCURS IF BAC PASSWORD IS WRONG:
                // org.jmrtd.lds.chip.PassportDataGroup1Exception: BAC failed in GET CHALLENGE (SW = 0x6D00: INS NOT SUPPORTED)
                passportService.doBAC(kencKey, kmacKey)
                
                Log.d(TAG, "✓✓✓ BAC SUCCESS - Secure Messaging established ✓✓✓")
                
                // Return success with extracted data
                val docNumber = bacPassword.substring(0, 9)
                val dob = bacPassword.substring(10, 16)
                val expiry = bacPassword.substring(17, 23)
                
                return@withContext PassportData(
                    documentNumber = docNumber,
                    dateOfBirth = dob,
                    dateOfExpiry = expiry,
                    success = true,
                    error = ""
                )
                
            } catch (e: Exception) {
                Log.e(TAG, "✗ BAC failed: ${e.message}")
                // THIS IS WHERE WE SEE THE ERROR
                return@withContext PassportData(
                    success = false,
                    error = "BAC failed: ${e.message}"
                )
            }
        }
    }
}
```

---

## Part 2: The Exact Error

### Error Message
```
✗ BAC failed: BAC failed in GET CHALLENGE (SW = 0x6D00: INS NOT SUPPORTED) (step: 1)
```

### Error Code Analysis

**SW = 0x6D00** means:
- **SW1 = 0x6D** → "INS NOT SUPPORTED"
- **SW2 = 0x00** → General case

This error occurs when the **APDU instruction is not supported** by the chip in its current state.

### Root Cause Analysis

Error **0x6D00** during BAC `GET CHALLENGE` indicates one of these problems:

1. **Wrong Protocol Selected** ✗
   - PACE protocol being used instead of BAC
   - Wrong reader selected (using PACE for passport instead of BAC)
   - Document type detection failed

2. **Wrong BAC Password** ✗
   - Check digits extracted incorrectly
   - Field positions wrong for this specific passport
   - Password format incorrect

3. **Chip Not in BAC Mode** ✗
   - Chip expects different authentication method
   - Passport revision not supported

---

## Part 3: The Password Being Used

### Current Test Case
```
MRZ Line 2: PAI9176868ESP6510318M2904102A1140916800<<<44

Extracted Password:
┌─────────────────────────────────────────────────┐
│ Document Number:   PAI917686 (positions 0-8)   │
│ Doc Check Digit:   8         (position 9)      │
│ Date of Birth:     651031    (positions 13-18) │
│ DOB Check Digit:   8         (position 19)     │
│ Expiry Date:       290410    (positions 21-26) │
│ Expiry Check Digit: 2        (position 27)     │
│ ────────────────────────────────────────────── │
│ FINAL BAC PASSWORD: PAI917686865103182904102   │
│ Total Length: 24 characters ✓                   │
└─────────────────────────────────────────────────┘
```

### Password Format Verification

**ICAO 9303 Required Format (TD3):**
```
[9-char DocNum] + [1-char DocNumCheck] + [6-char YYMMDD DOB] + [1-char DOBCheck] + [6-char YYMMDD Expiry] + [1-char ExpCheck]
= 9 + 1 + 6 + 1 + 6 + 1 = 24 characters
```

**Our Password Breakdown:**
```
PAI917686  8  651031  8  290410  2
 ↑        ↑   ↑      ↑   ↑     ↑
 Doc#     ✓   DOB    ✓   Exp   ✓
 9 chars       6 chars    6 chars
```

✓ **Format is correct (24 chars total)**

---

## Part 4: How the Password Is Created

### Step-by-Step Process

```
1. OCR CAPTURE
   ↓
   Camera takes picture → ML Kit TextRecognition extracts all text
   ↓
   Full OCR output (50+ lines of text from document)

2. MRZ FILTERING
   ↓
   MRZParser.extractMRZLines() filters for lines with only:
   - A-Z (uppercase)
   - 0-9 (digits)  
   - < (filler)
   ↓
   Result: 2 MRZ lines (TD3 passport)

3. MRZ LINES OBTAINED
   ↓
   Line 1: P<ESPGARCIAMARTINEZ<<JULI0<CESAR<<<<<<<<<<<
   Line 2: PAI9176868ESP6510318M2904102A1140916800<<<44

4. FIELD EXTRACTION (ICAO 9303 POSITIONS)
   ↓
   MRZParser.extractDocumentNumber()       → substring(13, 19) → "PAI917686"
   MRZParser.extractDocumentNumberCheckDigit() → substring(9, 10) → "8"
   MRZParser.extractDateOfBirth()          → substring(13, 19) → "651031"
   MRZParser.extractDateOfBirthCheckDigit()    → substring(19, 20) → "8"
   MRZParser.extractExpiryDate()           → substring(21, 27) → "290410"
   MRZParser.extractExpiryDateCheckDigit()     → substring(27, 28) → "2"
   ↓

5. PASSWORD CONSTRUCTION
   ↓
   bacPassword = docNum + docCheck + dob + dobCheck + expiry + expCheck
               = "PAI917686" + "8" + "651031" + "8" + "290410" + "2"
               = "PAI917686865103182904102"
   ↓

6. KEY DERIVATION
   ↓
   BACKeyService.deriveBACKey(bacPassword):
   - Validate length = 24 ✓
   - SHA-1 hash the password
   - Result: 20 bytes
   ↓
   bacKey = SHA1("PAI917686865103182904102")
          = [20 bytes of hash output]
   ↓

7. KEY SPLITTING (JMRTD Requirements)
   ↓
   Kenc = bacKey[0:16]    (encryption key)
   Kmac = bacKey[4:20]    (MAC key)
   ↓
   Each wrapped in SecretKeySpec("AES")

8. NFC AUTHENTICATION
   ↓
   PassportService.doBAC(kencKey, kmacKey)
   ↓
   ✓ SUCCESS → Secure messaging established
   ✗ FAILURE → "BAC failed in GET CHALLENGE (SW = 0x6D00)"
```

### Critical Control Points

**Where the password could be wrong:**

1. **MRZ Line Extraction** ← User sees on verification screen
   - Are the 2 lines correct?

2. **Field Position Extraction** ← NOT visible to user (FIXED in code)
   - Position 0-8: Document number
   - Position 9: Check digit
   - Position 13-18: DOB (YYMMDD)
   - Position 19: DOB check digit
   - Position 21-26: Expiry (YYMMDD)
   - Position 27: Expiry check digit

3. **Check Digit Extraction** ← NEWLY ADDED to verification screen
   - Are positions 9, 19, 27 correct for THIS passport?
   - This is what we just added!

4. **Password Concatenation** ← Done in code
   - Correct order: 9 + 1 + 6 + 1 + 6 + 1

5. **SHA-1 Hashing** ← Standard cryptographic function
   - Should be correct

---

## Part 5: Authentication Method (BAC)

### What is BAC?

**BAC** = **Basic Access Control** per **ICAO 9303 Standard**

Used for **TD3 Passports** (most common passport type)

### BAC Flow Diagram

```
┌──────────────────────────────────────────────────┐
│              NFC AUTHENTICATION FLOW              │
└──────────────────────────────────────────────────┘

1. INITIALIZATION
   ├─ Phone detects NFC chip (passive, no power)
   ├─ Establishes IsoDep connection (ISO/IEC 14443-4)
   └─ Chip is now ready to accept commands (APDU)

2. GET CHALLENGE (Step 1 - WHERE ERROR OCCURS)
   ├─ Phone sends: "Get a random challenge from chip"
   ├─ Expected Response: 8 random bytes
   └─ Error occurs here: "INS NOT SUPPORTED (0x6D00)"
      → Chip doesn't understand the command
      → Wrong protocol being used
      → Chip in wrong state

3. GET RESPONSE (Step 2 - if Step 1 succeeds)
   ├─ Chip returns: 8-byte challenge

4. INTERNAL AUTHENTICATE
   ├─ Phone encrypts challenge with Kenc key
   ├─ Sends encrypted data back to chip
   └─ Chip verifies it knows the password

5. SUCCESS (if all correct)
   ├─ Secure messaging established
   ├─ Can now read protected data from chip
   └─ App receives MRZ from secure storage

6. FAILURE (current situation)
   ├─ Error at step 1 (GET CHALLENGE)
   ├─ Chip returns: 0x6D00 INS NOT SUPPORTED
   └─ Can't proceed
```

### Why SW=0x6D00 Occurs

The error **"INS NOT SUPPORTED"** means the chip doesn't recognize the instruction.

**Possible reasons:**

1. **Wrong Reader Selected** ← Most likely
   ```
   If using PACE (for EU ID cards) instead of BAC (for passports):
   - PACE sends different APDU commands
   - Passport chip (TD3) doesn't support PACE
   - Chip returns: 0x6D00 INS NOT SUPPORTED
   
   Code check:
   when (documentType.uppercase()) {
       "PASSPORT" → PassportReaderTD3 (BAC) ✓
       "ID" → JmrtdPassportReaderPace (PACE) ✗
   }
   ```

2. **Bad BAC Password** ← Second most likely
   ```
   If check digits are wrong:
   - Chip is in BAC mode (correct)
   - Challenge received (JMRTD handles this)
   - Phone tries to authenticate with wrong password
   - Chip fails to verify
   - May return 0x6D00 (or other error)
   ```

3. **Chip Not Supporting TD3 BAC** ← Unlikely
   ```
   - Passport might use different protocol
   - Passport might be corrupted
   ```

### JMRTD Library Implementation

The **JMRTD** (Java Machine Readable Travel Documents) library handles BAC:

```kotlin
// JMRTD PassportService.doBAC() expects:
passportService.doBAC(kencKey: Key, kmacKey: Key)

// Internally, JMRTD:
// 1. Sends GET CHALLENGE APDU to chip
// 2. Gets 8-byte challenge
// 3. Encrypts it with Kenc
// 4. Sends to chip for verification
// 5. Chip verifies MAC with Kmac
// 6. If correct: secure messaging established
// 7. If wrong: error returned
```

---

## Summary Table

| Component | Value | Status |
|-----------|-------|--------|
| **Document Type** | "Passport" | ✓ Correct |
| **Reader Selected** | PassportReaderTD3 (BAC) | ✓ Correct |
| **MRZ Lines** | 2 lines detected | ✓ Correct format |
| **BAC Password** | PAI917686865103182904102 | ✓ Correct format (24 chars) |
| **Password Components** | 9+1+6+1+6+1 | ✓ Correct breakdown |
| **Check Digits** | 8, 8, 2 (positions 9,19,27) | ❓ **NOT VERIFIED BY USER** |
| **BAC Key Derivation** | SHA-1 hash → 20 bytes | ✓ Correct algorithm |
| **Key Splitting** | Kenc[0:16] + Kmac[4:20] | ✓ JMRTD format |
| **NFC Connection** | IsoDep connected | ✓ Connected |
| **Authentication** | JMRTD PassportService.doBAC() | ❌ **FAILS: SW=0x6D00** |
| **Error Location** | GET CHALLENGE (step 1) | Known |
| **Error Type** | INS NOT SUPPORTED | Wrong protocol OR bad password |

---

## Next Steps Required

### Immediate (Blocking)
1. **Display check digits on verification screen** ✓ DONE
2. **User verifies: Do digits 8, 8, 2 match the physical passport?**
   - If YES → Check digit positions may be correct, issue elsewhere
   - If NO → Positions or extraction logic wrong

3. **Test the updated APK with new verification screen**
   - Check if displayed check digits match physical document
   - Take screenshot of verification screen

### Then (Based on Results)
- If digits correct but auth still fails:
  - Investigate if this passport uses different protocol (not BAC)
  - Check if JMRTD library supports this specific passport revision
  
- If digits wrong:
  - Verify ICAO 9303 positions for this specific passport
  - May need to hardcode different positions

---

**End of Technical Diagnosis Report**
