{
  pkgs,
  home-manager,
  module,
  package,
}: let
  inherit (pkgs) lib;
  plugin = "example.sdPlugin";
  base = {
    home.username = "example";
    home.homeDirectory = "/home/example";
    home.stateVersion = "26.05";
    home.fileActivator = "legacy";
    programs.opendeck = {
      enable = true;
      deviceId = "sd-TEST";
      initialProfile = "Desk";
      profiles.Desk = {
        keys = [];
        sliders = [];
        infobars = [];
      };
      settings.statistics = false;
      autoStart = true;
      plugins.${plugin} = {
        files = {
          "manifest.json" = pkgs.writeText "example-manifest.json" ''{"Name":"Example","Actions":[]}'';
          "bin/example" = "${pkgs.hello}/bin/hello";
        };
        executables = ["bin/example"];
      };
      pluginSettings.${plugin}.port = 1234;
    };
  };
  evaluate = extra:
    (home-manager.lib.homeManagerConfiguration {
      inherit pkgs;
      modules = [module base extra];
    }).config;
  enabled = evaluate {};
  disabled = evaluate {programs.opendeck.enable = lib.mkForce false;};
  manual = evaluate {programs.opendeck.autoStart = lib.mkForce false;};
  files = enabled.xdg.configFile;
  targets = cfg: lib.filter (lib.hasPrefix "opendeck/") (lib.attrNames cfg.xdg.configFile);
  rejects = options: !(builtins.tryEval (evaluate {programs.opendeck = options;}).home.homeDirectory).success;
  projection = {
    defaultPackage = enabled.programs.opendeck.package == package && builtins.elem package enabled.home.packages;
    mutable = files."opendeck/settings.json".mutable;
    pluginMutable = files."opendeck/plugins/${plugin}/manifest.json".mutable;
    executableMutable = files."opendeck/plugins/${plugin}/bin/example".mutable;
    executable = files."opendeck/plugins/${plugin}/bin/example".executable;
    targets = targets enabled;
    selection = files."opendeck/profiles/sd-TEST.json".source;
    settings = files."opendeck/settings.json".source;
    pluginSettings = files."opendeck/settings/${plugin}.json".source;
    service = enabled.systemd.user.services.opendeck;
    expectedExecStart = "${lib.getExe package} --hide";
    disabledTargets = targets disabled;
    disabledService = disabled.systemd.user.services ? opendeck;
    manualService = manual.systemd.user.services ? opendeck;
    failures = map (a: a.message) (lib.filter (a: !a.assertion) enabled.assertions);
    invalid = {
      device = rejects {deviceId = lib.mkForce "sd-";};
      profilePath = rejects {profiles."../escape" = {};};
      pluginPath = rejects {plugins.${plugin}.files."../escape" = pkgs.writeText "escape" "";};
      executable = rejects {plugins.${plugin}.executables = lib.mkForce ["missing"];};
      selection = rejects {initialProfile = lib.mkForce "Missing";};
      password = rejects {pluginSettings.${plugin}.password = "not-a-secret-fixture";};
    };
  };
in
  pkgs.runCommand "opendeck-contract" {nativeBuildInputs = [pkgs.python3];} ''
    test -x ${package}/bin/opendeck
    test -s ${package}/lib/udev/rules.d/40-streamdeck.rules
    grep -Fx 'Exec=${package}/bin/opendeck' ${package}/share/applications/opendeck.desktop
    python ${./test-opendeck.py} ${pkgs.writeText "opendeck-module.json" (builtins.toJSON projection)}
    touch "$out"
  ''
