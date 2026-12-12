{
  flake.modules.homeManager.gnome-extensions =
{
   pkgs,
  ...
}:
let
  paperwm = pkgs.gnomeExtensions.paperwm.overrideAttrs (_: rec {
    version = "51.0.0";
    src = pkgs.fetchFromGitHub {
      owner = "paperwm";
      repo = "PaperWM";
      tag = "v${version}";
      hash = "sha256-m01roFOC/iGHWlKer6X/Qn+MWDl6NJ1YG0KPz3IiqH4=";
    };
  });
in
{
  home.packages = with pkgs; [
    paperwm
    gnomeExtensions.tailscale-qs
    gnomeExtensions.tailscale-status
    gnome-tweaks
    gnome-software
    gnomeExtensions.appindicator
    gnomeExtensions.gsconnect
    gnomeExtensions.dash-to-dock
    gnomeExtensions.blur-my-shell
    gnomeExtensions.clipboard-indicator
  ];
  
};
}