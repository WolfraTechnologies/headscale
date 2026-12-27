{ headscaleFork, stdenv }:

# Use the fork's locked toolchain, source and vendor hash together. Overriding
# nixpkgs' stock headscale source alone can leave an incompatible Go builder.
headscaleFork.packages.${stdenv.hostPlatform.system}.headscale.overrideAttrs {
  version = "0.29.9-per-user-magicdns";
  __intentionallyOverridingVersion = true;
}
