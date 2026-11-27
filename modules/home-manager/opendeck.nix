{opendeck}: {
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.opendeck;
  json = pkgs.formats.json {};
  safeComponent = value: value != "" && value != "." && value != ".." && !(lib.hasInfix "/" value);
  safeRelative = value: lib.all safeComponent (lib.splitString "/" value);
  files =
    {
      "settings.json" = json.generate "opendeck-settings.json" cfg.settings;
    }
    // lib.mapAttrs' (id: value: lib.nameValuePair "settings/${id}.json" (json.generate "opendeck-plugin-settings.json" value)) cfg.pluginSettings
    // lib.mapAttrs' (name: value: lib.nameValuePair "profiles/${cfg.deviceId}/${name}.json" (json.generate "opendeck-profile.json" value)) cfg.profiles
    // {"profiles/${cfg.deviceId}.json" = json.generate "opendeck-selected-profile.json" {selected_profile = cfg.initialProfile;};};
in {
  options.programs.opendeck = {
    enable = lib.mkEnableOption "OpenDeck with generation-owned writable JSON files";
    package = lib.mkOption {
      type = lib.types.package;
      default = opendeck;
      description = "Pinned OpenDeck package.";
    };
    autoStart = lib.mkOption {
      type = lib.types.bool;
      default = false;
      description = "Start OpenDeck with the graphical session.";
    };
    deviceId = lib.mkOption {
      type = lib.types.str;
      default = "";
      description = "OpenDeck device ID (sd- followed by the physical device serial).";
    };
    initialProfile = lib.mkOption {
      type = lib.types.str;
      default = "Default";
    };
    settings = lib.mkOption {
      inherit (json) type;
      default = {};
      description = "OpenDeck settings.json. Values enter the Nix store; never include secrets.";
    };
    profiles = lib.mkOption {
      type = lib.types.attrsOf json.type;
      default = {};
      description = "Raw OpenDeck disk profiles, keyed by profile name. Saved application changes are replaced on activation.";
    };
    pluginSettings = lib.mkOption {
      type = lib.types.attrsOf json.type;
      default = {};
      description = "Non-secret global plugin settings keyed by .sdPlugin directory name.";
    };
    plugins = lib.mkOption {
      type = lib.types.attrsOf (lib.types.submodule {
        options = {
          files = lib.mkOption {type = lib.types.attrsOf lib.types.path;};
          executables = lib.mkOption {
            type = lib.types.listOf lib.types.str;
            default = [];
          };
        };
      });
      default = {};
      description = "Plugin files keyed by .sdPlugin directory name. Listed executables are mutable copies because OpenDeck chmods them at startup; other assets are immutable. Disable in-app plugin updates.";
    };
  };
  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.match "sd-[A-Za-z0-9_-]+" cfg.deviceId != null;
        message = "OpenDeck requires the connected device's sd-<serial> identity.";
      }
      {
        assertion = lib.all safeComponent (lib.attrNames cfg.profiles ++ lib.attrNames cfg.plugins ++ lib.attrNames cfg.pluginSettings);
        message = "OpenDeck profile and plugin names must be single safe path components.";
      }
      {
        assertion = lib.all (plugin: lib.all safeRelative (lib.attrNames plugin.files) && lib.all (name: builtins.hasAttr name plugin.files) plugin.executables) (lib.attrValues cfg.plugins);
        message = "OpenDeck plugin files must use safe relative paths and declare every executable.";
      }
      {
        assertion = cfg.profiles ? ${cfg.initialProfile};
        message = "OpenDeck initialProfile must select a declared profile.";
      }
      {
        assertion = config.home.fileActivator == "legacy";
        message = "The experimental OpenDeck mutable declarations require Home Manager's legacy activator.";
      }
      {
        assertion = lib.all (value: (value.password or "") == "") (lib.attrValues cfg.pluginSettings);
        message = "Do not store OpenDeck plugin passwords in declarative JSON; use runtime credentials.";
      }
    ];
    home.packages = [cfg.package];
    xdg.configFile =
      lib.mapAttrs' (path: source:
        lib.nameValuePair "opendeck/${path}" {
          inherit source;
          mutable = true;
        })
      files
      // lib.concatMapAttrs (id: plugin:
        lib.mapAttrs' (path: source:
          lib.nameValuePair "opendeck/plugins/${id}/${path}" {
            inherit source;
            mutable = builtins.elem path plugin.executables;
            executable = builtins.elem path plugin.executables;
          })
        plugin.files)
      cfg.plugins;
    systemd.user.services.opendeck = lib.mkIf cfg.autoStart {
      Unit = {
        Description = "OpenDeck Stream Deck controller";
        After = ["graphical-session.target"];
        PartOf = ["graphical-session.target"];
      };
      Service = {
        # Start in the tray; the window is one click away.
        ExecStart = "${lib.getExe cfg.package} --hide";
        Restart = "on-failure";
        RestartSec = 5;
        UMask = "0077";
      };
      Install.WantedBy = ["graphical-session.target"];
    };
  };
}
