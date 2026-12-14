{ pkgs, lib, ... }:
let
  # Start the session if it isn't running yet, then open the Waydroid window
  openWaydroid = pkgs.writeShellApplication {
    name = "waydroid-open";
    runtimeInputs = [ pkgs.util-linux ];
    text = ''
      setsid -f waydroid session start >/dev/null 2>&1 || true
      sleep 5
      exec waydroid show-full-ui
    '';
  };
in
{
  virtualisation.waydroid.enable = true;
  virtualisation.waydroid.package = pkgs.waydroid.override { withNftables = true; };
  environment.systemPackages = [ pkgs.waydroid-helper ];

  home-manager.sharedModules = [
    (
      { ... }:
      {
        # Drop the stock launcher, which only runs `waydroid` and shows its help text
        xdg.desktopEntriesToHide = [
          {
            filename = "Waydroid";
            name = "Waydroid";
          }
        ];

        # Single launcher: start the session if needed, then open the Waydroid window
        xdg.desktopEntries.waydroid-open = {
          name = "Waydroid";
          genericName = "Android Container";
          exec = lib.getExe openWaydroid;
          icon = "waydroid";
          categories = [ "Utility" ];
        };
      }
    )
  ];
}
