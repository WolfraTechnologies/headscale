# Per-user MagicDNS production guide

## Behavior

With `dns.per_user_subdomains: true`:

- Untagged nodes are named only `<node>.<user>.<baseDomain>`.
- Tagged nodes keep `<node>.<baseDomain>`, including nodes with creator metadata.
- CLI users use their normalized account name. OIDC users also receive a stable
  `-<userID>` suffix so duplicate usernames cannot collide.
- Missing users receive `<node>.orphan-<nodeID>.<baseDomain>` instead of
  breaking unrelated network maps.
- User renames update connected clients and remove the old alias.

The setting defaults to `false`, which preserves stock names. Bare `<node>` is
not resolved in per-user mode; use the complete FQDN. ACLs and tailnet routes
do not change.

## Pinned package

Pin the fork as a flake input in Wolfra_IT and commit the reviewed `flake.lock`:

```nix
inputs.headscaleFork.url = "github:WolfraTechnologies/headscale";
```

Pass that input to the package so the source, Go toolchain and vendor hash
come from the same revision:

```nix
perUserHeadscale = pkgs.callPackage "${headscaleFork}/packaging/per-user-magicdns.nix" {
  inherit headscaleFork;
};
```

The 0.29.9 release includes the peer capability fix for mixed Tailscale
1.106 and older clients. Before upgrading from 0.28, review the
[release notes](../CHANGELOG.md) and [upstream upgrade guide](https://headscale.net/stable/setup/upgrade/).

## Build verification

Apply the package override in a disposable Wolfra_IT environment and leave the
setting disabled. Run exactly:

```sh
nix build --no-link --no-update-lock-file --no-write-lock-file \
  '.#nixosConfigurations.hub.config.system.build.toplevel'
```

Record the resulting immutable `/nix/store/...-nixos-system-hub-...` path.
A closure built for the previous release does not verify the new revision.

## Rollback rehearsal

In the disposable environment:

1. Boot the default-off closure and verify stock `<node>.<baseDomain>` names.
1. Set `services.headscale.settings.dns.per_user_subdomains = true` and verify
   untagged per-user names, tagged names, and old-alias removal.
1. Verify a TCP connection between clients on opposite sides of the 1.106
   boundary. A discovery ping alone does not test the tunnel.
1. Restore the previous closure, configuration and matching database backup
   and verify the previous behavior returns.

Do not perform production activation as part of this rehearsal.

## Production checklist

Production activation requires separate explicit approval. Before approval:

- Back up Headscale using the existing Hub backup service and verify the backup
  is restorable.
- Record the current system closure for rollback.
- Review untagged services' TLS names and issue replacement certificates if
  needed. Tagged services such as Jellyfin keep their existing names and certs.
- Enable the setting and verify connected clients, node deletion/recreation,
  user renames, tagged nodes, and old-alias absence.
- If validation fails, restore the recorded closure, previous configuration
  and matching database backup before starting the older release.

## Live validation

Follow the [integration runner guide](../cmd/hi/README.md), then run:

```sh
go run ./cmd/hi doctor
go run ./cmd/hi run '^Test(ResolveMagicDNS|ResolveTaggedMagicDNS|ResolveMagicDNSDefaultOff|MagicDNSLifecycle|CurlMixedCapVer)$'
```

Also require `go test ./...` and changed-file `golangci-lint` to pass on
`x86_64-linux` before publishing a release candidate.
