{
  flake.modules.nixos.postgres = { pkgs, ... }: {
    services.postgresql = {
      enable = true;
      package = pkgs.postgresql_18;
    };
    custom.imp.root.directories = [ "/var/lib/postgresql" ];

  };
}
