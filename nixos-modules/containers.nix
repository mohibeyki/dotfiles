{ lib, ... }:
{
  virtualisation.docker.rootless = {
    enable = true;
    setSocketVariable = true;
  };

  systemd.user.services.docker.unitConfig.ConditionUser = lib.mkForce "!@system";
}
