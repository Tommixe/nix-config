{
  flake.modules.nixos.hermes-docker =
    { config, ... }:
    let
      dataDir = "/srv/hermes_data";
    in
    {
      virtualisation.oci-containers = {
        backend = "docker";
        containers = {
          hermes = {
            image = "nousresearch/hermes-agent:latest";
            cmd = [ "gateway" "run" ];
            ports = [
              "8642:8642" # Gateway API
              "9120:9120" # Hermes Webapp
            ];
            volumes = [
              "${dataDir}:/opt/data"
              "/nix/store:/nix/store:ro"
            ];
            environment = {
            };
            environmentFiles = [
              config.sops.secrets."hermes-env".path
            ];
            autoStart = true;
            extraOptions = [
            ];
          };
        };
      };

      custom.imp.root.directories = [ dataDir ];

      systemd.tmpfiles.rules = [
        "d ${dataDir} 0750 1000 1000 -"
      ];

      networking.firewall = {
        allowedTCPPorts = [
          8642
          9120
        ];
      };

      sops.secrets."hermes-env" = {
        sopsFile = ./hermes.yaml;
        restartUnits = [ "hermes-agent.service" ];
      };


    };
}