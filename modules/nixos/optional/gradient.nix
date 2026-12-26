#https://github.com/giodamelio/nixos-configs/blob/f208e3bd76a9d59b0929876ef5492c63e6047cc9/nix/hosts/carbon/gradient.nix#L21
{

  flake.modules.nixos.gradient =

    {
      config,
      inputs,
      pkgs,
      ...
    }:
    {

      # Not need to import for unstable becuase already alnded in nixpkgs unstable channel, but for stable we need to import it from the flake inputs
      imports = [ inputs.gradient.nixosModules.default ];

      #environment.systemPackages = [
      #  # Build the CLI with the `nix` cargo feature enabled (wavelens/gradient#368
      #  # added the cargoFeatures arg to the gradient-cli package).
      #  (perSystem.gradient.gradient-cli.override { cargoFeatures = [ "nix" ]; })
      #];

      environment.systemPackages = [ inputs.gradient.packages.${pkgs.system}.gradient-cli ];

      services.gradient = {
        enable = true;
        domain = "ws02gradient.tzero.it";
        secrets.jwtFile = config.sops.secrets.gradient-jwtFile.path;
        secrets.cryptFile = config.sops.secrets.gradient-cryptFile.path;
        postgres.enable = true;
        worker.enable = true;
        #nginx.enable = true;
        #nginx.frontend = true;
        reverseProxy.nginx.manageTls = false;
        environmentVariables = {
          #GRADIENT_USE_TLS = false;
          GRADIENT_LISTEN_ADDR = "0.0.0.0";
        };
        #port = 4000;
      };

      services.gradient.state.users.admin = {
        email = config.global-var.user01-email01;
        password_file = "/var/lib/gradient-secrets/admin-password";
        superuser = true;
      };

      services.gradient.githubApp = {
        enable = true;
        id = 6311574;
        privateKeyFile = config.sops.secrets.gradient-github-app-pem.path;
        webhookSecretFile = config.sops.secrets.gradient-github-app-webhook.path;
      };

   

      #services.postgresql.package = pkgs.postgresql_18;

      networking.firewall.allowedTCPPorts = [
        3000
        80
      ]; # hydra runs on 4000, gradient runs on 3000

      custom.imp.root.directories = [
        "/var/lib/gradient"
        "/var/lib/gradient-secrets"
        "/var/lib/postgresql"
      ];

      sops.secrets = {
        gradient-jwtFile = {
          sopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
        };
        gradient-cryptFile = {
          sopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
        };
        gradient-github-app-pem = {
          sopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
        };
        gradient-github-app-webhook = {
          sopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
        };
      };

    };

}
