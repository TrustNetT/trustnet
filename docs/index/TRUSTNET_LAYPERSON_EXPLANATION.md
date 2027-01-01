# TrustNet in Simple Terms

**Created:** 2027-01-01
**Audience:** General users and non-technical readers

## What Is TrustNet?

TrustNet is a **community trust network**.

It helps people prove who they are using a government-issued document such as a passport or identity card.

The goal is for verified people to participate in services, communities, and transactions with more confidence and less repeated identity verification.

## How It Works

1. A person opens the TrustNetID app.
2. The person scans a passport or identity card.
3. The app reads and verifies the document.
4. The app creates a secure digital key on the person's phone.
5. The app creates a privacy-preserving identity record.
6. A TrustNet Node receives the verified registration and creates the person's digital identity.
7. The person can use that identity within TrustNet.

Raw passport and identity-card data should not be stored on the blockchain.

The person's private key should remain on their device.

## TrustNet Nodes

A TrustNet Node is like a local computer that:

- Takes part in the TrustNet network.
- Keeps and validates network activity.
- Provides RPC, REST, and web interfaces.
- Hosts optional features.
- Sends heartbeats and discovers other nodes.

Anyone can run a TrustNet Node. Each node can be identified and trusted according to its activity and reputation.

## TrustNet Registry

The TrustNet Registry is like a **directory and app store**.

It keeps track of:

- Which nodes exist.
- Whether nodes are healthy.
- Whether nodes are trusted.
- Which modules are available.
- Which modules can be safely downloaded.
- Which modules are obsolete or revoked.

The Registry does not control the blockchain by itself.

It helps nodes discover one another and distribute features.

## TrustNet Modules

Modules are optional features.

Examples:

- **Identity** - Register and verify users.
- **Transactions** - View and verify TrustNet transactions.
- **Keys** - Manage public and private identity keys.

A node downloads modules from a Registry.

The node can then:

- Install a module.
- Activate a module.
- Deactivate a module.
- Update a module.
- Remove a module.

## Identity Verification Example

A person wants to join TrustNet:

1. They open TrustNetID.
2. They scan their identity document.
3. The app verifies the document through its NFC chip.
4. The app connects to a TrustNet Node.
5. The Node registers the person.
6. The person receives a reusable digital identity.

## Why This Matters

TrustNet aims to provide:

- One secure identity verification process.
- Reusable verified identity.
- Less repeated document submission.
- Independent nodes instead of one central operator.
- Optional features through modules.
- Privacy-preserving identity records.
- Device-held private keys.
- Transparent node and Registry reputation.

## Simple Summary

> TrustNet is a network that lets verified people prove their identity and trustworthiness while letting independent computers provide and validate those services.
