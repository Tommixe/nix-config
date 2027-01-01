# Dedicated unprivileged read-only SSH account for infrastructure monitoring.
# Key-only, no sudo, not in any privileged group; systemd-journal only so
# journalctl works without root.  The public key lives in ./monitor.pub.
{
  flake.modules.nixos.monitor =
    { pkgs, lib, ... }:
    let
      monitorKey = lib.trim (builtins.readFile ./monitor.pub);
    in
    {
      users.groups.monitor = { };

      users.users.monitor = {
        isSystemUser = true;
        group = "monitor";
        shell = pkgs.bash;
        home = "/var/lib/monitor";
        createHome = true;
        extraGroups = [ "systemd-journal" ];
        hashedPassword = "!";

        openssh.authorizedKeys.keys = [
          "no-agent-forwarding,no-port-forwarding,no-X11-forwarding,no-pty,no-user-rc ${monitorKey}"
        ];
      };

      # Keep the account's home on impermanent hosts.
      custom.imp.root.directories = [ "/var/lib/monitor" ];
    };
}
