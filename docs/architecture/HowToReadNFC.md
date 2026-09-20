How to Read an NFC Passport Chip Using MRZ
Extracted via OCR
How to Read an NFC Passport Chip Using MRZ Extracted via
OCR
This document provides a complete, technical explanation of how an app can read and
authenticate an NFC-enabled passport using MRZ data extracted from an OCR scan of the
passport’s data page. This is the same flow used by ReadID Me, IDnow, Onfido, and
government identity apps.
1. Overview
Modern passports contain an NFC chip compliant with ICAO 9303. To access this chip, the app
must perform Basic Access Control (BAC). BAC requires three values found in the MRZ:
▪Document number
▪Date of birth (YYMMDD)
▪Date of expiry (YYMMDD)
These values are extracted using OCR from the passport’s data page. Once BAC succeeds, the
chip can be read to obtain DG1 (biographical data), DG2 (face image), and EF.SOD (security
object).
2. Step-by-Step Workflow
Step 1: Capture MRZ Using OCR
The app takes a photo of the passport’s data page and extracts the two MRZ lines. From these
lines, the app must parse:
▪Document number
▪Date of birth
▪Date of expiry
▪Check digits for each field
These fields appear in fixed positions according to ICAO 9303.
Step 2: Validate MRZ Checksums
Each MRZ field includes a checksum digit. The app must validate:
▪
Document number checksum
Copilot may make mistakes
1▪Date of birth checksum
▪Date of expiry checksum
▪Composite checksum
This ensures the OCR output is correct before attempting BAC.
Step 3: Derive BAC Keys
BAC uses the MRZ fields to derive two cryptographic keys:
▪Kenc (encryption key)
▪Kmac (MAC key)
The derivation process:
1. Concatenate MRZ fields and their check digits.
2. Compute:
▪
Kseed = SHA1(MRZinfo)
3. Split Kseed into two 8-byte keys.
4. Adjust parity bits.
1.
These keys are used to establish a secure session with the passport chip.
Step 4: Start NFC Session
The app initiates an NFC session:
▪Android: NfcAdapter.enableReaderMode
▪iOS: NFCTagReaderSession
The passport chip appears as an ISO7816 tag.
Step 5: Perform BAC Authentication
The app sends the derived BAC keys to the chip. If BAC succeeds, the chip unlocks and allows
access to its data groups.
If BAC fails, the MRZ OCR is incorrect.
Step 6: Read EF.COM
EF.COM indicates which data groups are present on the chip:
▪DG1 (biographical data)
▪DG2 (face image)
▪DG3 (fingerprints)
▪DG14 (security info)
Step 7: Read DG1 (Biographical Data)
DG1 contains:
Copilot may make mistakes
2▪Name
▪Document number
▪Date of birth
▪Sex
▪Nationality
▪Expiry date
This data is used to verify the identity.
Step 8: Read DG2 (Face Image)
DG2 contains a JPEG2000 facial image. This can be used for face matching against a selfie.
Step 9: Read EF.SOD (Security Object)
EF.SOD contains:
▪Hashes of all DGs
▪Country signing certificate
▪Document signing certificate
▪Signature over the hashes
Step 10: Perform Passive Authentication
Passive Authentication verifies document authenticity:
1. Compute hash of DG1 and DG2.
2. Compare with hashes stored in SOD.
3. Verify SOD signature using CSCA certificates.
1.
If all checks pass, the document is authentic.
3. Summary of the Full Flow
StepActionInputOutput
1OCR MRZPassport photoMRZ fields
2Validate MRZMRZChecksums OK
3Derive BAC keysMRZ fieldsKenc, Kmac
4NFC sessionPhone NFCISO7816 tag
5BACKeysSecure session
6Read DG1NFCBiographical data
7Read DG2NFCFace image
8Read SODNFCHashes + certificates
9Passive AuthDG1/DG2/SODAuthenticity result
Copilot may make mistakes
34. Why CAN Is Not Needed
Passports use BAC, not PACE, so:
▪No CAN
▪No PIN
▪No user input beyond MRZ capture
This is why apps like ReadID Me can read passports using only a photo of the data page.
5. Implementation Notes
▪OCR accuracy is critical; checksum validation prevents incorrect BAC attempts.
▪BAC is mandatory for ICAO passports.
▪DG2 images are JPEG2000 and may require a dedicated decoder.
▪Passive Authentication requires a trust store of CSCA certificates.
6. Next Steps
To continue development, consider implementing:
▪Android BAC module
▪iOS BAC module
▪Cross-platform MRZ → BAC → NFC pipeline
▪Certificate trust store management
This document serves as a technical reference for building an NFC passport reader based on
MRZ OCR extraction.
Copilot may make mistakes
4