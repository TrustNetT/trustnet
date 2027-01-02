# TrustNet Outbound Connectivity and Registry Updates

**Created:** 2027-01-02
**Status:** Discussion reference
**Scope:** Network update model and article accuracy

## Question

If a TrustNet Node or Registry only creates outbound connections and does not
accept public Internet connections, how does it receive Registry updates and
display current information to the user?

## Plain-English Answer

An outward-only Node or Registry needs a known endpoint that can receive and
relay updates.

The general flow is:

1. The Node or Registry opens an outgoing connection.
2. It sends a heartbeat or state update to a reachable Registry or relay.
3. The remote endpoint receives and stores the update.
4. The sender periodically updates it or maintains an open connection.
5. The Registry or local interface reads the stored state and presents it to the user.

The Node and Registry do not need public inbound access if:

- The computers are on the same private network.
- A trusted relay or Registry is already reachable from the Internet.
- The remote service is only being contacted from the local system.

For Internet-wide communication, at least one relay or Registry must be publicly
reachable unless a private network, VPN, or tunnel is used.

## Current TrustNet Status

The current VM architecture contains a Registry prototype and Node interfaces,
but outbound heartbeat federation is not implemented end to end.

The implemented Registry API currently returns fixed local component records.
It does not yet:

- Accept real Node heartbeats.
- Synchronize with peer Registries.
- Maintain live reputation changes.
- Poll remote registries automatically.
- Discover or merge Internet endpoints.

Therefore, public-facing text and articles should not claim live federation.
Local Node/Registry UI information is currently prototype or locally configured
state.

## Implementation Options for Later Discussion

### Option 1: Public Relay or Registry

Nodes open HTTPS or P2P connections outward. A public relay or Registry receives
heartbeats, stores status, and provides discovery.

Advantages:

- Simple from the user's network perspective.
- No public inbound configuration on the user's computer.
- Supports Internet-wide discovery.

Tradeoffs:

- Relay availability becomes important.
- Authentication and trust are required.
- Privacy and abuse controls are needed.

### Option 2: Private Network or VPN

Nodes and Registries communicate over a private network. The Registry can be
unreachable from the public Internet.

Advantages:

- Easier local privacy.
- No public relay dependency.

Tradeoffs:

- Does not connect independent networks automatically.
- Requires VPN, tunnel, or manually configured endpoints.

### Option 3: Peer-to-Peer P2P

Nodes maintain outbound and inbound P2P connections through configured peers.
They synchronize blockchain state and discovery records.

Advantages:

- Decentralized model.
- Consistent with the TrustNet consensus direction.

Tradeoffs:

- NAT and firewall traversal complexity.
- Stronger security and peer-authentication requirements.
- Harder local support experience.

## Article Safe Wording

For current material, use:

"TrustNet services can keep their management interfaces local while still making
outward connections to trusted relays or Registry endpoints. However, live
Internet federation and heartbeat synchronization are not yet implemented."
