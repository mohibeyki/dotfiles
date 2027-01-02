{ ... }:
{
  imports = [
    ./session.nix
    ./desktop-apps.nix
    ./hyprland.nix
    ./niri.nix
    ./monitor-menu.nix
    ./mangohud.nix
    ./dux.nix
    ./theme.nix
    ./browser.nix
    ./llm-serving
    ./seafile.nix
  ];
}
