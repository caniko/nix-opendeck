# nix-opendeck

OpenDeck 2.14.0 for `x86_64-linux`, packaged from the upstream Debian release.
Run `nix build github:caniko/nix-opendeck` to build it, or use
`overlays.default` to add `pkgs.opendeck` to your own package set.

## Home Manager

Import `inputs.nix-opendeck.homeManagerModules.default`. The module requires
Home Manager's legacy file activator with writable file declarations. Use the
same Home Manager revision as this flake by setting
`inputs.home-manager.follows = "nix-opendeck/home-manager"` in your flake.

```nix
{
  imports = [inputs.nix-opendeck.homeManagerModules.default];
  home.fileActivator = "legacy";
  programs.opendeck = {
    enable = true;
    autoStart = true;
    deviceId = "sd-YOUR_DEVICE_SERIAL";
    initialProfile = "Desk";
    profiles.Desk = {
      keys = [];
      sliders = [];
      infobars = [];
    };
    settings.statistics = false;
  };
}
```

Activation replaces managed JSON with the declared settings and profiles.
Keep secrets out of `settings` and `pluginSettings`; those values go into
the Nix store. Declare plugin assets in `plugins.<id>.files` and list any
executables in `plugins.<id>.executables` so OpenDeck can change their
permissions. Disable in-app updates for plugins managed this way.

On NixOS, add the package to `services.udev.packages` in your system
configuration, not in Home Manager:

```nix
services.udev.packages = [inputs.nix-opendeck.packages.x86_64-linux.opendeck];
```

After switching, reconnect the device to apply `40-streamdeck.rules`. On
other Linux distributions, install the rules through the host's udev setup.

## OBS plugin: private use only

`PenguinzTech/obs-opendeck` has no upstream license grant. Its packaging
expression is exposed only as `legacyPackages.x86_64-linux.obs-opendeck` for
authorized private use. Do not publish or upload its source or build output
to a public cache. The default package, overlay, and CI checks do not build
or use it. The repository's MIT license does not cover the plugin or change
OpenDeck's GPL license.

## Checks

`nix flake check --max-jobs 2 --cores 4` builds the package, checks formatting,
and tests the Home Manager module with a synthetic plugin. It does not require
a physical device.
