# Spanish DNI MRZ-PACE Password Format - CRITICAL SPECIFICATION

## ICAO 9303 TD1 Format (Spanish DNI Back)

### MRZ Structure (3 lines × 30 characters each)

**Line 1:** Document Type
```
Position  Content
0         Type (I=ID card, P=Passport, etc.)
1-3       Issuing State (ESP for Spain)
5-13      Document Number (9 chars, positions 5-14 in 1-indexed)
```

**Line 2:** Personal Data
```
Position  Content                    Length
0-5       Date of Birth (YYMMDD)    6
6         DOB Check Digit            1
7         Spare                      1
8-13      Document Expiry (YYMMDD)  6
14        Expiry Check Digit         1
15-21     Personal Number            7
22        Personal Check Digit       1
23-29     Composite Check Digit      1 + filler
```

**Line 3:** Names (Surname << Given Names)
```
(Not used for PACE password)
```

## PACE Password Derivation

### Format (EXACT - No deviation allowed)

The MRZ-PACE password is a concatenation of:

```
DocumentNumber + DocumentNumberCheckDigit +
DateOfBirth + DateOfBirthCheckDigit +
DateOfExpiry + DateOfExpiryCheckDigit
```

**CRITICAL:** 
- Document number does NOT include the `<` padding character
- All check digits are INCLUDED
- All fields are concatenated as a STRING, not binary
- Order is EXACT

### Example (Real Spanish DNI)

Extracted from MRZ lines:

```
MRZ Line 1: IESP BKI169706<<<<<<...
            ^    ^^^^^^^^^^^
            |    Document number (positions 5-13)
            |    
            Document type + Country

MRZ Line 2: 6510319 <> 290718 5....
            ^^^^^^^ ^^ ^^^^^^ ^
            DOB CD  |  Expiry CD
            |       spare
            DOB check digit
```

**Extract:**
- Document Number (Line 1, pos 5-13): "BKI169706" (9 chars, without the < padding)
- Document Number Check Digit (Line 1, pos 14): "9" (from the line)
- DOB (Line 2, pos 0-5): "651031" (6 chars)
- DOB Check Digit (Line 2, pos 6): "9" (1 char)
- Expiry (Line 2, pos 8-13): "290718" (6 chars)
- Expiry Check Digit (Line 2, pos 14): "5" (1 char)

**Password String:**
```
BKI169706 + 9 + 651031 + 9 + 290718 + 5
= "BKI1697069651031929071825"
```

**Hash:**
```
SHA-1 (password_string) → 20 bytes
Truncate to 16 bytes → AES-128 key
```

## Common Mistakes (NOT to repeat)

### ❌ WRONG: Including < character
```
"BKI169706<" + "651031" + "290718"  
```
This will produce the WRONG password!

### ❌ WRONG: Extracting only 6-char dates
```
DOB = substring(0, 6)  → "651031" (missing check digit)
Expiry = substring(8, 13) → "290718" (missing check digit)
```
Must include check digits!

### ❌ WRONG: Using < as placeholder
The `<` is ONLY for OCR readability. It does NOT appear in the password.

### ❌ WRONG: Wrong OID in MSE:Set AT
Using hardcoded OID with wrong last byte (02 instead of 01).
Use `mseSetAtSimple()` to let chip use its defaults from EF.CardAccess.

## Algorithm Specification

```
SHA-1(password_string) [20 bytes]
→ Truncate to first 16 bytes
→ Use as AES-128 key for PACE decryption/encryption
```

## Extraction Code (CORRECT)

For TD1 (Spanish DNI) MRZ:

```kotlin
// Get all 3 MRZ lines
val lines = mrzText.split("\n").map { it.trim().replace(" ", "") }

// Extract document number WITHOUT the < character
val docNumber = lines[0].substring(5, 14)  // "BKI169706"
val docNumberCD = lines[0].substring(14, 15)  // Check digit

// Extract DOB WITH check digit
val dob = lines[1].substring(0, 6)  // "651031"
val dobCD = lines[1].substring(6, 7)  // "9"

// Extract Expiry WITH check digit
val expiry = lines[1].substring(8, 14)  // "290718"
val expiryCD = lines[1].substring(14, 15)  // "5"

// Construct password string
val passwordString = docNumber + docNumberCD + dob + dobCD + expiry + expiryCD
// = "BKI1697069651031929071825"

// Hash and derive key
val key = SHA1(passwordString).truncate(16)
```

## Status

**Verified:** With user's specification  
**Last Updated:** July 25, 2026  
**Mandatory Implementation:** All fields must match exactly as specified
