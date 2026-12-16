{ pkgsUnstable, ... }:
{
  # Native connector: lets the PWAsForFirefox extension talk to the firefoxpwa runtime.
  # The manifest it ships lists allowed_extensions = [ "firefoxpwa@filips.si" ].
  programs.firefox.nativeMessagingHosts = [ pkgsUnstable.firefoxpwa ];

  # Install the extension itself (AMO slug: pwas-for-firefox).
  programs.firefox.policies.ExtensionSettings."firefoxpwa@filips.si" = {
    install_url = "https://addons.mozilla.org/en-US/firefox/downloads/latest/pwas-for-firefox/latest.xpi";
    installation_mode = "force_installed";
    default_area = "menupanel";
  };

  # Installed PWAs are created at runtime with `firefoxpwa site install <url>`,
  # which writes desktop entries to ~/.local/share/applications.
  home.packages = [ pkgsUnstable.firefoxpwa ];
}
