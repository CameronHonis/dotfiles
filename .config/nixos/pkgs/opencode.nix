# opencode bumped to the latest upstream release.
#
# Builds from upstream's own Nix packaging (nix/opencode.nix, nix/node_modules.nix)
# inside the release source tree, instead of nixpkgs' opencode. nixpkgs lags
# behind upstream and its postPatch/node_modules steps no longer match newer
# source trees, so they cannot be reused by overriding version/src.
#
# To bump: change `version`, `src.hash`, and `nodeModulesHash` (see AGENTS.md).
prev:

let
  version = "2.4.5";
  src = prev.fetchFromGitHub {
    owner = "anomalyco";
    repo = "opencode";
    tag = "v${version}";
    hash = "sha256-PnQXm5mhKi014TBzIMDoiueihZO8Sk7FoP2S3Vlqk44=";
  };
  # Upstream's nix/hashes.json has sha256-LhAICCt8oDBwcwwxDf11PBxJPgKx9gz0TcLcWEoSxp4=
  # for x86_64-linux, which this nixpkgs' bun@1.4.4 does not reproduce. Pinned to
  # the output built here instead (reproduced across two builds).
  nodeModulesHash = "sha256-mdDpx06d+ua9sjCe5WP1Y+e2CiO0ucWsORkNVeZ/+3g=";
  node_modules = prev.callPackage "${src}/nix/node_modules.nix" { hash = nodeModulesHash; };
in
(prev.callPackage "${src}/nix/opencode.nix" { inherit node_modules; }).overrideAttrs (old: {
  # upstream derives the version from packages/cli/package.json plus a "+<rev>"
  # suffix (e.g. "2.4.5+dirty"); report the plain release version instead.
  # The source is unchanged, only the reported version string differs.
  __intentionallyOverridingVersion = true;
  inherit version;
  # OpenTUI's X11 clipboard fallback dlopens libxcb.so.1. Nix's loader cannot
  # find it, so clipboard reads report "not supported" on GNOME Wayland.
  postFixup = (old.postFixup or "") + ''
    wrapProgram $out/bin/opencode --prefix LD_LIBRARY_PATH : ${prev.lib.makeLibraryPath [ prev.libxcb ]}
  '';
})
