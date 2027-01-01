# TrustNet Build Artifacts

**Created:** 2027-01-01
**Status:** Preserved build artifact; source build instructions should be used before publication

## TrustNet Registry Executable

The root `trustnet` executable has been moved to:

```text
build/artifacts/trustnet
```

It is an ELF64 x86-64 executable built with GCC and Go.

Purpose identified from embedded symbols and linked repository source:

- TrustNet registry prototype executable.
- Loads `config/development.yaml` or a user-selected YAML configuration.
- Uses memory or SQLite registry storage.
- Creates test nodes.
- Updates node lifecycle states.
- Prints registry and state statistics.
- Uses the source in `cmd/trustnet/main.go`.

Source files:

- [main.go](../../cmd/trustnet/main.go)
- [registry.go](../../internal/registry/registry.go)
- [memory.go](../../internal/registry/memory.go)
- [sqlite.go](../../internal/registry/sqlite.go)
- [config.go](../../internal/config/config.go)

Artifact properties:

```text
Size: 7.2 MB
SHA-256: ede50b1fb4e4ee7476009fed4bbecad9220eedc346d9defcd8d3d07067c81ea
Architecture: x86-64
Format: ELF64
Build compiler metadata: GCC 13.3.0
```

The recorded SHA-256 should be compared after rebuilding or copying. A binary should not be published until:

1. Its source commit is known.
2. Its architecture matches the target deployment.
3. It is rebuilt reproducibly or its provenance is recorded.
4. It is scanned for secrets and personal data.
5. It is placed behind the normal public publishing workflow.

This artifact is not an official production daemon until verified against a reproducible build.
