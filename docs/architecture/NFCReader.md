Development Plan: NFC-Based Passport and ID Document Reader App

This document outlines a complete, structured plan to build an application similar to ReadID Me, capable of reading and validating passports and ID documents equipped with NFC chips. It covers scope, architecture, protocols, security, UX, and roadmap.

1. Scope and Supported Document Types

Phase 1: ICAO 9303 ePassports (MVP)

MRZ scanning (manual or OCR)

BAC authentication

Reading DG1 (biographical data)

Reading DG2 (face image)

Reading EF.SOD (security object)

Passive Authentication (PA)

Phase 2: National eID Cards

Support for PACE (CAN/PIN-based access)

Country-specific trust stores

Phase 3: Residence Permits & Other eDocuments

Additional DGs

Extended certificate validation

2. Technology Stack

Mobile Platforms

Android (Kotlin)

NfcAdapter for NFC communication

JMRTD + BouncyCastle for ICAO protocols

iOS (Swift)

NFCTagReaderSession for ISO7816 tags

Open-source ICAO reader libraries

Backend (Optional for Future Versions)

Certificate trust store

OCSP/CRL validation

Audit logging

3. MRZ Capture and Parsing

Input Methods

Manual entry (initial MVP)

OCR (ML Kit, Tesseract, or commercial SDK)

MRZ Parsing

Extract:

Document number

Date of birth

Date of expiry

Names

Nationality

Validate ICAO checksums

Deliverables

MRZ parser module

Unit tests with real MRZ samples

4. NFC Chip Access (Passport Flow)

Android Implementation

Enable reader mode using NfcAdapter.enableReaderMode

Use JMRTD to:

Perform BAC using MRZ-derived keys

Open PassportService

Read:

EF.COM

DG1

DG2

EF.SOD

iOS Implementation

Use NFCTagReaderSession with ISO7816 tags

Implement BAC → DG1/DG2 → SOD reading

Deliverables

Shared PassportReader abstraction

Platform-specific implementations

5. Security Validation

Passive Authentication (PA)

Parse SOD

Extract DG hashes

Compute DG1/DG2 hashes and compare

Verify SOD signature against CSCA/DOC certificates

Active Authentication (AA) (Optional)

Detect cloned chips

Deliverables

SecurityStatus model

Certificate trust store

6. Data Models

Core Models

PassportData

DG1

DG2

SOD

SecurityStatus

PersonIdentity

Name

DOB

Document number

Nationality

SecurityStatus

PA result

AA result

DG hash validation

Storage Strategy

Phase 1: No persistent storage (privacy-first)

Phase 2: Encrypted local cache (optional)

7. Identity Verification Logic

Document-Level Checks

MRZ checksum validation

Passive Authentication

Document expiry validation

Person-Level Checks

Compare DG1 data with user-provided data

Optional: Selfie capture + face recognition vs DG2 image

Decision Engine

Verified

Suspicious

Failed

8. User Experience and Flow

UX Flow

Select document type

MRZ capture (manual or OCR)

NFC scan guidance screen

Chip reading progress

Security validation

Result display

UX Requirements

Clear error messages

Retry logic

Accessibility support

Localization

9. Privacy, Security, and Compliance

Privacy Principles

Local-only processing (Phase 1)

No network calls except certificate updates

Permissions

NFC

Camera (OCR/selfie)

Compliance

GDPR documentation

Data retention policy

10. Testing and Validation

Test Documents

Multiple passports from different countries

Various chip positions and cover thickness

Technical Tests

BAC success rate

PA correctness

Error handling

Security Tests

Tampered DG1/DG2 vs SOD

Invalid signatures

11. Roadmap for Advanced Features

Phase 2

PACE + CAN/PIN for national eID cards

Backend certificate management

Phase 3

KYC integration

Liveness detection

SDK for third-party apps

Summary

This plan provides a complete blueprint for building an NFC-based passport and ID document reader similar to ReadID Me. It covers protocols, architecture, security, UX, and future expansion, ensuring a robust and scalable solution.