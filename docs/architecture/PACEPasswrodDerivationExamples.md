PACE Password Derivation Examples
PACE Password Derivation Examples
This document provides clear, practical examples of how PACE (Password Authenticated Connection Establishment) passwords are derived for different identity document types. PACE is used by TD1 and TD2 identity cards, while passports (TD3) use BAC instead.
PACE can use one of several password sources:
    • MRZ-based password (derived from MRZ fields)
    • CAN (Card Access Number)
    • PIN
    • PUK
Each method is illustrated below.

1. MRZ-Based PACE (TD1 - 3 Lines × 30 Characters)
TD1 documents (national ID cards) may support MRZ-based PACE. The password is derived from specific MRZ fields.
Example MRZ (TD1)
Line 1:
IDESP12345678<9<<<<<<<<<<<<<<<
Line 2:
9001018M3001012ESP<<<<<<<<<<<
Line 3:
GARCIA<<JULIO<CESAR<<<<<<<<<<
Extracted Fields
    • Document Number: 12345678<
    • Document Number Check Digit: 9
    • Date of Birth: 900101
    • DOB Check Digit: 8
    • Date of Expiry: 300101
    • Expiry Check Digit: 2
Construct PACE Password String
12345678<9 9001018 3001012
Concatenated:
12345678<990010183001012
Derive Key Seed
Kseed = SHA1(MRZ_PACE_string)
PACE uses this seed to establish secure messaging.

2. MRZ-Based PACE (TD2 - 2 Lines × 36 Characters)
TD2 documents (older ID cards, some visas) also support MRZ-based PACE.
Example MRZ (TD2)
Line 1:
IDESP<GARCIA<<JULIO<CESAR<<<<<<
Line 2:
12345678<9ESP9001018M3001012<<<<
Extracted Fields
    • Document Number: 12345678<
    • Document Number Check Digit: 9
    • Date of Birth: 900101
    • DOB Check Digit: 8
    • Date of Expiry: 300101
    • Expiry Check Digit: 2
Construct PACE Password String
12345678<9 9001018 3001012
Concatenated:
12345678<990010183001012
Derive Key Seed
Kseed = SHA1(MRZ_PACE_string)

3. CAN-Based PACE (Most Modern EU ID Cards)
Many EU identity cards use a CAN (Card Access Number) printed on the card.
Example
CAN: 123456
PACE password:
"123456"
PACE then performs:
    • Password mapping to key seed
    • Diffie-Hellman or ECC key exchange
    • Secure messaging establishment
No MRZ is required.

4. PIN-Based PACE (High-Security eIDs)
Some national eIDs require a PIN for PACE.
Example
PIN: 482913
PACE password:
"482913"
Used for:
    • High-assurance authentication
    • Digital signature activation

5. PUK-Based PACE (Unblocking)
If the PIN is blocked, PACE can run with a PUK.
Example
PUK: 98345127
PACE password:
"98345127"
Used only for PIN unblocking.

6. Summary Table
Document Type
Protocol
Password Source
Example
TD3 Passport
BAC
MRZ (Line 2)
1234567897 9001014 3001012
TD1 ID Card
PACE
MRZ or CAN
12345678<990010183001012
TD2 ID Card
PACE
MRZ or CAN
12345678<990010183001012
EU eID
PACE
CAN
123456
High-Security eID
PACE
PIN
482913
Blocked eID
PACE
PUK
98345127

This document provides a complete reference for PACE password derivation across all supported identity document types.