{harbor}: {
  imports = with harbor.treefmtModules; [
    core-nix
    core-toml
    python-python
  ];
  flakeCheck = false;
  projectRootFile = "flake.nix";
}
