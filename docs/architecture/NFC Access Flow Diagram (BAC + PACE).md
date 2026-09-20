                         ┌──────────────────────────┐
                         │        START APP         │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ User selects document     │
                         │ type (Passport / ID Card) │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Capture data page image   │
                         │ (camera)                  │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ OCR MRZ extraction        │
                         │ TD3 → 2 lines             │
                         │ TD1 → 3 lines             │
                         │ TD2 → 2 lines             │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Parse MRZ fields          │
                         │ - Doc number              │
                         │ - DOB                     │
                         │ - Expiry                  │
                         │ - Check digits            │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Validate MRZ checksums    │
                         └────────────┬─────────────┘
                                      │
                     ┌────────────────┴────────────────┐
                     │                                 │
                     v                                 v
       ┌──────────────────────────┐        ┌──────────────────────────┐
       │ Checksums FAIL           │        │ Checksums OK             │
       │ Show error + retry OCR   │        └────────────┬─────────────┘
       └──────────────────────────┘                     │
                                                        v
                         ┌──────────────────────────┐
                         │ Derive access password    │
                         │ TD3 → BAC (MRZinfo)       │
                         │ TD1/TD2 → PACE (MRZ/CAN)  │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Start NFC session         │
                         │ - Enable reader mode      │
                         │ - Wait for ISO7816 tag    │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Tag detected              │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Run access protocol       │
                         │ TD3 → BAC                 │
                         │ TD1/TD2 → PACE            │
                         └────────────┬─────────────┘
                                      │
                     ┌────────────────┴────────────────┐
                     │                                 │
                     v                                 v
       ┌──────────────────────────┐        ┌──────────────────────────┐
       │ Access FAIL              │        │ Secure session OK        │
       │ Retry NFC                │        └────────────┬─────────────┘
       └──────────────────────────┘                     │
                                                        v
                         ┌──────────────────────────┐
                         │ Read EF.COM               │
                         │ Discover available DGs    │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Read DG1 (biographical)   │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Read DG2 (face image)     │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Read EF.SOD               │
                         │ - DG hashes               │
                         │ - Certificates            │
                         │ - Signature               │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Perform security checks   │
                         │ - Hash comparison         │
                         │ - Signature validation    │
                         │ - AA (if supported)       │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Identity verification     │
                         │ - DG1 vs user data        │
                         │ - Optional: selfie match  │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │ Show result               │
                         │ - Document data           │
                         │ - Security status         │
                         │ - Verification outcome    │
                         └────────────┬─────────────┘
                                      │
                                      v
                         ┌──────────────────────────┐
                         │            END            │
                         └──────────────────────────┘
