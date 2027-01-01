{
  pkgs,
  ...
}:
{
  environment.systemPackages = with pkgs; [
    nixfmt
    statix

    python3
    nodejs
    uv

    jq
    just
    k9s
    kubectl
    kubernetes-helm
    lazygit
    talosctl
    tree-sitter
  ];
}
