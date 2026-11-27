{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  dpkg,
  wrapGAppsHook3,
  openssl,
  fontconfig,
  udev,
  gtk3,
  gdk-pixbuf,
  cairo,
  glib,
  webkitgtk_4_1,
  libsoup_3,
  dbus,
  libxcb,
  libxkbcommon,
  libayatana-appindicator,
  gst_all_1,
}:
stdenv.mkDerivation (final: {
  pname = "opendeck";
  version = "2.14.0";
  src = fetchurl {
    url = "https://github.com/nekename/OpenDeck/releases/download/v${final.version}/opendeck_${final.version}_amd64.deb";
    hash = "sha256-tBOCcRMOop3GrO2D/X4wGBplmTUdj9L6ye2aeLq+plY=";
  };
  nativeBuildInputs = [autoPatchelfHook dpkg wrapGAppsHook3];
  buildInputs = [openssl fontconfig udev gtk3 gdk-pixbuf cairo glib webkitgtk_4_1 libsoup_3 dbus libxcb libxkbcommon stdenv.cc.cc.lib gst_all_1.gst-plugins-base];
  runtimeDependencies = [libayatana-appindicator];
  unpackPhase = ''
    runHook preUnpack
    dpkg-deb -x "$src" source
    runHook postUnpack
  '';
  dontBuild = true;
  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r source/usr/* "$out/"
    mkdir -p "$out/lib/udev/rules.d"
    cp source/etc/udev/rules.d/40-streamdeck.rules "$out/lib/udev/rules.d/"
    # Tauri locates resources relative to the executable, also after wrapping.
    substituteInPlace "$out/share/applications/opendeck.desktop" \
      --replace-fail 'Exec=opendeck' "Exec=$out/bin/opendeck"
    runHook postInstall
  '';
  meta = {
    description = "Stream Deck controller with OpenAction plugin support";
    homepage = "https://github.com/nekename/OpenDeck";
    license = lib.licenses.gpl3Plus;
    platforms = ["x86_64-linux"];
    mainProgram = "opendeck";
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
  };
})
