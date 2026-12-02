{ modules, ... }:
{
  # Hypervolt work setup: the home-manager module plus the system side of the yubikey
  # (pcscd and udev rules) that its comments ask for on NixOS.
  imports = [ modules.nixos.yubikey ];

  home-manager.users.toniogela.imports = [ modules.home-manager.hypervolt ];
}
