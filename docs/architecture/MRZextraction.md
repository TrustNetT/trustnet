MRZ Field Positions for BAC and PACE (TD1, TD2, TD3 Documents)

This document provides a complete reference for extracting MRZ fields required for Basic Access Control (BAC) and Password Authenticated Connection Establishment (PACE) across all ICAO 9303 document types:

TD3 — Passports (2 lines × 44 characters)

TD1 — ID Cards (3 lines × 30 characters)

TD2 — ID Cards (2 lines × 36 characters)

It includes exact character positions, examples, and usage notes for identity document NFC access.

1. Overview

Modern identity documents store personal and biometric data in an NFC chip. To access this chip securely, applications must use:

BAC (Basic Access Control) — used primarily by passports (TD3)

PACE (Password Authenticated Connection Establishment) — used by ID cards (TD1, TD2)

Both protocols rely on specific MRZ fields to derive cryptographic keys.

2. TD3 (Passports) — 2 Lines × 44 Characters

Used for: Passports, ePassports, some residence permits.

Line 1

Document type, issuing country, name — not used for BAC.

Line 2 (BAC Fields)

Positions: 1–44

Field

Positions

Length

Used for BAC

Document Number

1–9

9

✔

Document Number Check Digit

10

1

✔

Nationality

11–13

3

✘

Date of Birth (YYMMDD)

14–19

6

✔

DOB Check Digit

20

1

✔

Sex

21

1

✘

Date of Expiry (YYMMDD)

22–27

6

✔

Expiry Check Digit

28

1

✔

Optional Data

29–42

14

✘

Composite Check Digit

43

1

✘

Example

123456789<7GBR9001014M3001012<<<<<<<<<<<<<<

Extracted BAC fields:

Document Number: 123456789

Doc No Check Digit: 7

DOB: 900101

DOB Check Digit: 4

Expiry: 300101

Expiry Check Digit: 2

3. TD1 (ID Cards) — 3 Lines × 30 Characters

Used for: National ID cards, EU ID cards, some residence permits.

TD1 documents do not use BAC. They use PACE, and the password may be:

MRZ-based

CAN (Card Access Number)

PIN

PUK

MRZ Layout

Line 1

Document type, issuing country, document number.

Line 2

Date of birth, sex, expiry date, nationality.

Line 3

Name fields.

PACE MRZ Password Fields (TD1)

Field

Line

Positions

Used for PACE

Document Number

Line 1

6–14

✔

Doc No Check Digit

Line 1

15

✔

Date of Birth (YYMMDD)

Line 2

1–6

✔

DOB Check Digit

Line 2

7

✔

Date of Expiry (YYMMDD)

Line 2

9–14

✔

Expiry Check Digit

Line 2

15

✔

Notes

TD1 MRZ-based PACE uses a similar field set to BAC but across two lines.

Many TD1 cards instead require CAN (6 digits) printed on the card.

4. TD2 (ID Cards) — 2 Lines × 36 Characters

Used for: older ID cards, some visas, some residence permits.

TD2 documents do not use BAC. They use PACE.

MRZ Layout

Line 1

Document type, issuing country, name.

Line 2

Document number, DOB, expiry, nationality.

PACE MRZ Password Fields (TD2)

Field

Positions

Used for PACE

Document Number

1–9

✔

Doc No Check Digit

10

✔

Date of Birth (YYMMDD)

14–19

✔

DOB Check Digit

20

✔

Date of Expiry (YYMMDD)

22–27

✔

Expiry Check Digit

28

✔

Notes

TD2 MRZ field positions resemble TD3 but with shorter line length.

PACE is mandatory for TD2 documents.

5. Summary Table (All MRZ Types)

MRZ Type

Lines

Used For

BAC?

PACE?

Fields Used

TD3

2 × 44

Passports

✔

Optional

DocNo, DOB, Expiry (+ check digits)

TD1

3 × 30

ID Cards

✘

✔

DocNo, DOB, Expiry (+ check digits)

TD2

2 × 36

ID Cards

✘

✔

DocNo, DOB, Expiry (+ check digits)

6. Implementation Notes

< padding characters must be preserved when extracting MRZ fields.

OCR errors must be caught using MRZ checksum validation.

BAC is used only for passports (TD3).

PACE is used for all ID cards (TD1, TD2).

Some ID cards require CAN instead of MRZ-based PACE.

7. Related Reference Topics

MRZ Parsing Logic

BAC Key Derivation

PACE Protocol Overview

NFC Passport Reading Workflow

DG1 and DG2 Data Structures

This document serves as a complete reference for extracting MRZ fields required for BAC and PACE authentication across all ICAO document types.