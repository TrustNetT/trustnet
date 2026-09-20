[Start]
   |
   v
[User selects document type]
   |
   v
[Capture data page image]
   |
   v
[OCR MRZ (lines 1–2 / 1–3)]
   |
   v
[Parse MRZ fields]
   - Document number
   - DOB (YYMMDD)
   - Expiry (YYMMDD)
   - Check digits
   |
   v
[Validate MRZ checksums]
   |
   +--> [Checksums FAIL] --> [Show error + retry OCR] --> (back to OCR)
   |
   v
[Derive access keys]
   - TD3: BAC (Kenc, Kmac from MRZinfo)
   - TD1/TD2: PACE password (MRZ or CAN/PIN)
   |
   v
[Start NFC session]
   - Enable reader mode
   - Wait for ISO7816 tag
   |
   v
[Tag detected]
   |
   v
[Run access protocol]
   - TD3: BAC with Kenc/Kmac
   - TD1/TD2: PACE with password
   |
   +--> [Access FAIL] --> [Show error + retry NFC] --> (back to Start NFC)
   |
   v
[Secure session established]
   |
   v
[Read EF.COM]
   - Discover available DGs
   |
   v
[Read DG1]
   - Biographical data (name, DOB, doc number, nationality, expiry)
   |
   v
[Read DG2]
   - Face image (JPEG2000)
   |
   v
[Read EF.SOD]
   - DG hashes
   - Signing certificates
   - Signature
   |
   v
[Perform security checks]
   - Hash comparison (DG1/DG2 vs SOD)
   - Signature verification (CSCA/DOC certs)
   |
   v
[Compute SecurityStatus]
   - PA OK / FAIL
   - AA (if supported)
   |
   v
[Identity verification logic]
   - Compare DG1 vs user data
   - Optional: selfie vs DG2 face
   |
   v
[Result screen]
   - Document data
   - Security status
   - Verification outcome
   |
   v
[End]
