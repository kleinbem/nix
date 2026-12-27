# Architecture

High-level conductor structure and OpenTofu IaC boundary for `nix`.

## System Overview

```mermaid
flowchart LR
  Just["justfile + .just/"] --> Siblings["Sibling Flake Repos (nix-config, nix-presets, nix-packages, ...)"]
  Tools["tools/gen-iac-data.sh"] --> Data["infra/inventory.json + infra/personas.json"]
  Data --> Infra["infra/ (OpenTofu: Cloudflare, GitHub, Google, NetBird, Garage)"]
```

## Layout & Key Entry Points

| Path | Role | Key Entry Points |
|---|---|---|
| `justfile` | Interactive workspace hub and cross-repo NixOS build/deploy recipes. | `justfile` |
| `tools/` | Bootstrap (`tools/bootstrap.sh`), IaC data generation (`tools/gen-iac-data.sh`), history protobuf/rebuild tools (`tools/rebuild_history.py`, `tools/history_protobuf.py`, `tools/test_rebuild_history.py`), and fleet helper scripts. | `tools/bootstrap.sh`, `tools/gen-iac-data.sh`, `tools/ci-check.sh` |
| `infra/` | Fleet-coupled OpenTofu modules consuming generated inventory and persona JSON from `nix-config`. | `infra/` |
| `docs/` | Operational documentation and runbooks. | `docs/` |

## Invariants

1. **No root flake:** `nix` is a conductor directory only (`nix-config` is the primary consumer flake); `.envrc` loads `../nix-devshells#workspace`.
2. **Generated IaC inputs:** `infra/` reads generated inventory/persona JSON produced from `nix-config` rather than duplicating host lists by hand.
3. **Self-contained IaC isolation:** Standalone infrastructure with no `inventory.nix` dependency belongs in its own repository, not `infra/`.
