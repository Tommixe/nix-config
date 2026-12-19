{
  flake.modules.nixos.binary-cache =
    { config, pkgs, ... }:
    {

     
      services.harmonia = {
        cache.enable = true;
        signKeyPaths = [ config.sops.secrets.cache-sig-key.path ];
      };

    
      sops.secrets.cache-sig-key = {
        sopsFile = ../../hosts/${config.networking.hostName}/secrets.yaml;
      };


    };
}
