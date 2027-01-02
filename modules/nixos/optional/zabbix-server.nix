{
  flake.modules.nixos.zabbix-server =
    {
      pkgs,
      lib,
      ...
    }:
    {
      #https://github.com/heywoodlh/nixos-configs/tree/master/nixos/roles/monitoring

      #services.zabbixServer.enable = true;

      services.zabbixServer = {
        enable = true;
        package = pkgs.zabbix74.server;
        # Only the local web frontend talks to the server; no need to expose
        # the trapper on the tailnet.
        listen.ip = "127.0.0.1";
        database.type = "pgsql";
        extraPackages = with pkgs; [
          nettools
          nmap
          traceroute
        ];
      };

      services.zabbixWeb = {
        enable = true;
        package = pkgs.zabbix74.web;
        httpd.virtualHost = {
          listen = [
            {
              ip = "127.0.0.1";
              port = 8080;
            }
          ];
        };
      };

      services.nginx.virtualHosts = {
        "zabbix.tzero.it" = {
          forceSSL = true;
          enableACME = true;
          locations."/".proxyPass = "http://127.0.0.1:8080";
          extraConfig = ''
            proxy_set_header  X-Script-Name /;
            proxy_set_header  X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_pass_header Authorization;
          '';
        };
      };

      # technically not needed on the server, but good for testing.
      services.zabbixAgent = {
        enable = true;
        package = lib.mkForce pkgs.zabbix74.agent2;
        server = "cloud01,127.0.0.1";
      };
    };
}
