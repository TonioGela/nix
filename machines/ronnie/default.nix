{
  pkgs,
  pkgsUnstable,
  modules,
  ...
}:
{
  imports = with modules.nixos; [
    ./hardware
    audio
    niri
    noctalia
    plymouth
    printers
    de-channel
    esp
    fixhub
    gpu-screen-recorder
    greetd
    lanzaboote
    minidlna
    network
    nix-ld
    postgres
    power
    quiet-boot
    security
    sops
    steam
    tailscale
    trimui
    udisks
    virtualisation
    wifi
  ];

  home-manager.users.toniogela.imports = with modules.home-manager; [
    calibre
    modernfontstacks
    firefox
    git
    retro-gaming
    rust
    scala
    vscodium
    zathura
    claude
    foot
    gif
    gpg
    hide-desktop-entries
    kitty
    microscope-viewer
    minesweep
    mpv
    neovim
    nix-tools
    pass
    todo
    wormhole
    yazi
    zsh
  ];

  boot.kernelPackages = pkgs.linuxPackages_latest;
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

  # Keep tailscaled off the boot path: start it with the graphical session instead of multi-user.target.
  systemd.services.tailscaled.wantedBy = pkgs.lib.mkForce [ "graphical.target" ];
  networking.hostName = "ronnie";

  programs.zsh.enable = true;
  users.defaultUserShell = pkgs.zsh;

  fonts.packages = [
    pkgs.nerd-fonts.sauce-code-pro
    pkgs.vegur
  ];
  time.timeZone = "Europe/Rome";
  i18n.defaultLocale = "en_GB.UTF-8";
  i18n.extraLocales = [ "it_IT.UTF-8/UTF-8" ];

  users.users.toniogela.isNormalUser = true;
  users.users.toniogela.extraGroups = [
    "wheel"
    "gamemode"
    "lpadmin"
    "scanner"
    "input"
    "kvm"
    "dialout"
    "ydotool"
  ];

  services.udev.extraRules = ''
    # Epilogue GB Operator
    SUBSYSTEM=="usb", ATTR{idVendor}=="16d0", ATTR{idProduct}=="123d", MODE="0666"
    KERNEL=="ttyACM*", SUBSYSTEMS=="usb", ATTRS{idVendor}=="16d0", MODE="0666"
    # Fake CSR BT dongle, for Dolphin Bluetooth Passthrough (Dolphin detaches btusb itself)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0a12", ATTRS{idProduct}=="0001", MODE="0660", GROUP="input"
    # Geek szitman supercamera USB microscope (non-UVC), for microscope-viewer
    SUBSYSTEM=="usb", ATTR{idVendor}=="0329", ATTR{idProduct}=="2022", MODE="0666"
    # TP-Link UB500 (RTL8761BU), same purpose
    SUBSYSTEM=="usb", ATTRS{idVendor}=="2357", ATTRS{idProduct}=="0604", MODE="0660", GROUP="input"
  '';
  services.udev.packages = [ pkgs.game-devices-udev-rules ];

  # See modules/nixos/sops.nix
  sops.defaultSopsFile = ./secrets.yml;

  services.hardware.bolt.enable = true;

  nix.settings = {
    extra-substituters = [
      "https://noctalia.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

  programs.tack = {
    enable = true;
    package = pkgsUnstable.tack;
  };

  home-manager.users.toniogela = {
    home.packages = [
      pkgs.qbittorrent
      pkgsUnstable.vesktop
      pkgs.mkvtoolnix
      pkgs.mediainfo
      pkgs.ffmpeg-full
      pkgs.footage
      (pkgs.writeShellScriptBin "whatsapp-video" ''
        # usage: whatsapp-video in.mp4 [out.mp4] — 720p, small enough for WhatsApp's 16 MB cap
        exec env -u LD_LIBRARY_PATH ${pkgs.ffmpeg-full}/bin/ffmpeg -hide_banner -loglevel error -stats \
          -i "$1" -vf scale=-2:720 -c:v libx264 -crf 28 -preset slow -c:a aac -b:a 96k "''${2:-''${1%.*}-whatsapp.mp4}"
      '')
      pkgs.sops
      pkgs.gnumeric
      pkgsUnstable.prismlauncher
    ];

    programs.nh = {
      nhFile = "/home/toniogela/.config/nix/configuration.nix";
      nhAttrPath = "ronnie";
      deployments = [
        {
          configurationName = "eddie";
          configurationKind = "nixos";
          targetHost = "eddie.shrimp-pogona.ts.net";
          tailscale = true;
        }
        {
          configurationName = "gilderien";
          configurationKind = "nixos";
          targetHost = "gilderien.toniogela.dev";
          installable = true;
        }
        {
          configurationName = "angus";
          configurationKind = "nixos";
          targetHost = "angus.shrimp-pogona.ts.net";
          tailscale = true;
        }
      ];
    };

    git = {
      username = "Antonio Gelameris";
      email = "toniogela89@gmail.com";
      signingKey = "0x1D9D8B09A88D614A";
    };

    gpg = {
      defaultSigningKeyId = "0x6D2351BB1BF7ACA9";
      trustedKeyId = "0x6D2351BB1BF7ACA9";
      sshKeys = [ "65014B28CA93A00A77A764610942A029901F5E77" ]; # Keygrip of the 0x6D2351BB1BF7ACA9
    };

    vscodium.profileFile = "nixos";

    firefox.additionalExtensions = [
      {
        shortId = "my-online-learning-downloader";
        uuid = "{1b6043a9-46df-4352-adf6-553ce26b9106}";
      }
      {
        shortId = "fabamore-do-more-faba";
        uuid = "fabamore@mircobabini.dev";
      }
      {
        shortId = "video-downloadhelper";
        uuid = "{b9db16a4-6edc-47ec-a1f4-b86292ed211d}";
      }
    ];

    # Not on addons.mozilla.org
    programs.firefox.policies.ExtensionSettings."magnolia@12.34" = {
      install_url = "https://gitflic.ru/project/magnolia1234/bpc_uploads/blob/raw?file=bypass_paywalls_clean-latest.xpi";
      installation_mode = "force_installed";
      default_area = "menupanel";
    };
    programs.firefox.profiles.default.settings."extensions.quarantineIgnoredByUser.fabamore@mircobabini.dev" =
      true;

    xdg.desktopEntriesToHide = [
      {
        filename = "cups";
        name = "Manage Printing";
      }
      {
        filename = "mpv";
        name = "mpv Media Player";
      }
      {
        filename = "nixos-manual";
        name = "NixOS Manual";
      }
      {
        filename = "nvim";
        name = "Neovim wrapper";
      }
      {
        filename = "org.gnome.Loupe";
        name = "Image viewer";
      }
    ];
  };
}
