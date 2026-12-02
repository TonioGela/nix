{
  pkgs,
  pkgsUnstable,
  lib,
  config,
  ...
}:
let
  es_de_version = "357718352";
  es_de_home_path = "$HOME/.config/"; # it will use an ES-DE folder
  cores_path = "/etc/profiles/per-user/toniogela/lib/retroarch/cores"; # This is necessary as I use home.useUserPackages
  syncthingEnabled = config.retroGaming.syncthing.enable;

  emulationStationDE-unwrapped = pkgs.appimageTools.wrapType2 {
    name = "emulationstation-de-unwrapped";
    pname = "emulationstation-de";
    version = es_de_version;
    src = pkgs.fetchurl {
      url = "https://gitlab.com/es-de/emulationstation-de/-/package_files/${es_de_version}/download";
      sha256 = "sha256-q8KZmhI4X4V3W9P5hvqJHHa2nfN5H3wS5MeDzzw2MPU=";
    };
  };
  # This wrapping is necessary with my configuration as libgit2 used by es-de
  # does not support zdiff3 and downloading themes is impossible
  emulationStationDE = pkgs.writeShellScriptBin "emulationstation-de" ''
    EMPTY_DIR=$(mktemp -d)
    trap 'rm -rf "$EMPTY_DIR"' EXIT

    ARGS=(--dev-bind / /)
    [ -e "$HOME/.config/git" ] && ARGS+=(--bind "$EMPTY_DIR" "$HOME/.config/git")

    exec ${lib.getExe pkgs.bubblewrap} "''${ARGS[@]}" \
      ${lib.getExe emulationStationDE-unwrapped} --home ${es_de_home_path} "$@"
  '';
in
{
  options.retroGaming.syncthing.enable = lib.mkOption {
    type = lib.types.bool;
    default = true;
    description = "Sync RetroArch saves/states through eddie. Off also hides the Syncthing Web UI launcher icon.";
  };

  config = {
  programs.retroarch = {
    enable = true;
    package = pkgsUnstable.retroarch-bare;
    settings = import ./retroarch-settings.nix { pkgs = pkgsUnstable; };
    # Every core.<something>.enable uses pkgs.libretro.<something>
    cores = {
      mesen.enable = true;
      mgba.enable = true;
      snes9x.enable = true;
      gambatte.enable = true;
      swanstation.enable = true;
      dosbox-pure.enable = true;
      freej2me-plus = {
        enable = true;
        package = pkgsUnstable.callPackage ./freej2me-plus.nix { };
      };
    };
  };

  # recursive: system/ must stay writable, freej2me writes freej2me_system/ there
  home.file.".config/retroarch/system" = {
    source = ./bios;
    recursive = true;
  };
  home.packages = [ emulationStationDE ];

  home.file.".config/ES-DE/custom_systems/es_find_rules.xml".text = ''
    <ruleList>
        <core name="RETROARCH">
            <rule type="corepath">
            <entry>${cores_path}</entry>
            </rule>
        </core>
    </ruleList>
  '';

  # The core grabs the keyboard, so auto game focus kicks in and blocks hotkeys
  home.file.".config/retroarch/config/FreeJ2ME-Plus/FreeJ2ME-Plus.cfg".text = ''
    input_auto_game_focus = "0"
  '';

  # Upstream j2me only knows SquirrelJME; same-named custom system replaces it
  home.file.".config/ES-DE/custom_systems/es_systems.xml".text = ''
    <systemList>
        <system>
            <name>j2me</name>
            <fullname>Java 2 Micro Edition (J2ME)</fullname>
            <path>%ROMPATH%/j2me</path>
            <extension>.jar .JAR .7z .7Z .zip .ZIP</extension>
            <command label="FreeJ2ME-Plus">%EMULATOR_RETROARCH% -L %CORE_RETROARCH%/freej2me_plus_libretro.so %ROM%</command>
            <platform>j2me</platform>
            <theme>j2me</theme>
        </system>
    </systemList>
  '';

  home.file.".config/ES-DE/settings/es_settings.xml".source =
    config.lib.file.mkOutOfStoreSymlink ./es_settings.xml;

  # Saves/states synced through eddie with the trimui (see modules/nixos/syncthing.nix)
  services.syncthing = lib.mkIf syncthingEnabled {
    enable = true;
    settings = {
      devices.eddie.id = "ITEN6PF-J4WDTDK-3RLD4ZB-7RSI4FG-JVK4KMU-2MOJTL3-3OYH7ON-JZAMZQB";
      folders.retroarch-saves = {
        path = "${config.home.homeDirectory}/.config/retroarch/saves";
        devices = [ "eddie" ];
      };
    };
  };

  # Syncthing ships syncthing-ui.desktop; this overrides it to hide the icon when syncthing is off
  xdg.desktopEntries.syncthing-ui = lib.mkIf (!syncthingEnabled) {
    name = "Syncthing Web UI";
    noDisplay = true;
  };

  xdg.desktopEntries.emulationstation-de = lib.mkIf pkgs.stdenv.hostPlatform.isLinux {
    name = "EmulationStation";
    exec = "emulationstation-de %U";
    categories = [ "Game" ];
    icon = ./ES-DE.ico;
    comment = "EmulationStation Desktop Edition";
  };
  };
}
