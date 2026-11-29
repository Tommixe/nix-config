{
  flake.modules.nixos.postgres =
    { config, lib, ... }:
    {
      services.postgresql.enable = true;

      services.postgresql.authentication = lib.optionalString (config.users.users ? hydra) ''
        local all hydra peer map=hydra
      '';

      custom.imp.root.directories = [ "/var/lib/postgresql" ];

    };
}
