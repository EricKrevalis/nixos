{ lib, pkgs, ... }:

{
  # screen locker. colors from stylix's swaylock target.
  programs.swaylock = {
    enable = true;
    settings = {
      indicator-radius = 90;
      indicator-thickness = 8;
    };
  };

  # lock the screen before any suspend and on loginctl lock-session (the power menu's lock action).
  # no idle timeout, locks only on demand or before sleep.
  services.swayidle = {
    enable = true;
    events = {
      before-sleep = "${lib.getExe pkgs.swaylock} -f";
      lock         = "${lib.getExe pkgs.swaylock} -f";
    };
  };
}
