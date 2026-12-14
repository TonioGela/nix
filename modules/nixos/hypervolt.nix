{ modules, config, ... }:
{
  # Hypervolt work setup: the home-manager module plus the system side of the yubikey
  # (pcscd and udev rules) that its comments ask for on NixOS.
  imports = [ modules.nixos.yubikey ];

  home-manager.users.toniogela.imports = [ modules.home-manager.hypervolt ];

  # GitLab token (gitlab_token in machines/ronnie/secrets.yml), used by glab/terraform via
  # the home-manager module and by sbt below for the GitLab package registry.
  sops.secrets.gitlab_token.owner = "toniogela";

  # ~/.sbt/.credentials for the GitLab package registry. Only the token is encrypted;
  # the rest is plain text here.
  sops.templates.sbt-credentials = {
    owner = "toniogela";
    group = "users";
    mode = "0600";
    path = "/home/toniogela/.sbt/.credentials";
    content = ''
      realm=GitLab Packages Registry
      host=gitlab.com
      user=oauth2
      password=${config.sops.placeholder.gitlab_token}
    '';
  };
  systemd.tmpfiles.rules = [ "d /home/toniogela/.sbt 0700 toniogela users -" ];
}
