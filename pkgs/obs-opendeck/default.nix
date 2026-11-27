{
  lib,
  rustPlatform,
  src,
}:
rustPlatform.buildRustPackage (final: {
  pname = "obs-opendeck";
  version = "0.1.0-unstable-5c729e1";
  inherit src;
  # src is a locked, non-flake input, not a derivation: reading this lock is IFD-free.
  cargoLock.lockFile = src + "/Cargo.lock";
  postInstall = ''
    plugin="$out/share/opendeck/plugins/io.pngz.obs.sdPlugin"
    mkdir -p "$plugin"
    cp -r plugin/. "$plugin/"
    ln -s "$out/bin/obs-opendeck" "$plugin/obs-opendeck-x86_64-unknown-linux-gnu"
  '';
  meta = {
    description = "Native OBS WebSocket v5 plugin for OpenDeck";
    longDescription = "Upstream grants no license. For authorized private use only; do not redistribute or publish to a public cache.";
    homepage = "https://github.com/PenguinzTech/obs-opendeck";
    # The pinned repository has no license grant; do not label it open source.
    license = lib.licenses.unfree;
    platforms = ["x86_64-linux"];
    mainProgram = "obs-opendeck";
  };
  passthru.pluginId = "io.pngz.obs.sdPlugin";
  passthru.pluginFiles =
    lib.listToAttrs (map (path: {
      name = builtins.unsafeDiscardStringContext (lib.removePrefix "${src}/plugin/" (toString path));
      value = path;
    }) (lib.filesystem.listFilesRecursive (src + "/plugin")))
    // {
      "obs-opendeck-x86_64-unknown-linux-gnu" = "${final.finalPackage}/bin/obs-opendeck";
    };
  passthru.pluginExecutables = ["obs-opendeck-x86_64-unknown-linux-gnu"];
})
