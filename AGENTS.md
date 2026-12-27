# AGENTS.md

Conductor for the Nix side of the fleet. It has no `flake.nix`: it holds `just` recipes,
`.agent/`, `tools/`, `infra/`, and the `.envrc` that loads `../nix-devshells#workspace`.
The real work is in the sibling repos (`nix-config`, `nix-presets`, `nix-hardware`,
`nix-packages`, `nix-devshells`, `nix-templates`); `nix-config` is the root flake and has its
own `AGENTS.md`. The `kleinbem-fleet` skill maps every repo and fleet-wide recipe.

- **Recipes:** `just` opens the interactive hub, which lists the recipes of this justfile and
  nix-config's. `just --list` shows only the justfile of the directory you're in; nix-config's
  shadows this one inside it, and `just in nix-config <recipe>` runs one from here.
- **Fresh clone of only this repo:** run `bash tools/bootstrap.sh` first. `just` can't parse
  until `kleinbem/` exists, because `.just/common.just` and `.just/jj.just` link into it.
- **Local sibling edits:** `OVERRIDES` in `common.just` turns every sibling into an
  `--override-input` to its checkout, so builds pick up unpushed changes.
- **`infra/`** is live OpenTofu (Cloudflare, GitHub secrets, Google, NetBird, Garage). It
  lives here because it reads `infra/personas.json` and `infra/inventory.json`, which this
  repo's `tools/gen-iac-data.sh` generates from nix-config's `iac/data.nix` (sources:
  `inventory.nix`, `personas.nix`). Applying it needs Martin's YubiKey for sops.
  New self-contained Terraform goes in its own repo.

## Deploy model

Every NixOS host runs comin (`my.deploy.comin`, nix-config `modules/nixos/comin.nix`): it
polls the `production` branch of kleinbem/nix-config and switches to each new signed head.
nixos-nvme switches only overnight (`deployAt`).

- `nix-config/.github/workflows/promote-production.yaml` advances `production` after a green build-all
  and the cache gate. A manual run can promote any SHA that passes the cache gate.
- comin refuses a head that isn't a descendant of what it last deployed, so promoting an older
  SHA doesn't roll hosts back: roll back with a signed revert commit on top.
- A `testing-<host>` branch on top of `production` is a per-host canary, applied with
  `switch-to-configuration test`; deleting it returns the host to `production`.
- Something applied locally (`just apply` here, `just dev::apply` in nix-config) stays until
  comin's next switch to `production`. `just in nix-config deployment::deploy-fleet` (colmena)
  pushes out of band.

## Before configuration work

Read nix-config's generated ground truth first: `nix-config/docs/INFRASTRUCTURE.yaml`,
`nix-config/docs/OPTIONS.md`, `nix-config/docs/SYSTEM_REFERENCE.md`. Regenerate it with
`just dev::sync-agent` in nix-config. Local rules and ADRs: `.agent/rules.md`, `.agent/rules/`,
`.agent/decisions/`.

## Protected paths (human review required)

Unattended runs must open `--draft` PRs without auto-merge for changes touching:
- `infra/` (live OpenTofu for Cloudflare, GitHub secrets, NetBird, Garage, and Google)
- `tools/gen-iac-data.sh`
- `.github/workflows/`
