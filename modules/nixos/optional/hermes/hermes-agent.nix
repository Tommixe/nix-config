{ inputs, ... }:
{
  flake.modules.nixos.hermes-agent =

    { config, ... }:
    let
      user = config.global-var.user01;
      userHome = config.users.users.${user}.home;
      hermesGroup = config.services.hermes-agent.group;
    in
    {

      imports = [ inputs.hermes-agent.nixosModules.default ];

      services.hermes-agent = {
        enable = true;
        container = {
          enable = true;
          # Podman instead of Docker. The podman module persists /var/lib/containers,
          # so the image and the container's writable layer survive reboots.
          backend = "podman";
          hostUsers = [ user ];
          extraVolumes = [
            # Read-only skills shared with the agent (see settings.skills.external_dirs)
            "${userHome}/skills:/skills:ro"
            # Shared read-write folder between user01 and the agent
            "${userHome}/hermes:/hermes:rw"
          ];
        };
        #settings.model.default = "anthropic/claude-sonnet-4";
        environmentFiles = [ config.sops.secrets."hermes-env".path ];
        addToSystemPackages = true;

        settings = {
          model = {
            provider = "openrouter";
            base_url = "https://openrouter.ai/api/v1";
            default = "openrouter/free";
          };
          # Top-level `toolsets` is deprecated and ignored, use per-platform toolsets
          platform_toolsets = {
            cli = [ "all" ];
          };
          # terminal.cwd is left to the module default (/data/workspace in the container)
          terminal = {
            backend = "local";
            timeout = 180;
          };
          compression = {
            enabled = true;
            threshold = 0.85;
          };
          # compression.summary_model is deprecated, configure it here instead
          auxiliary = {
            compression = {
              provider = "openrouter";
              model = "openrouter/free";
            };
          };
          memory = {
            memory_enabled = true;
            user_profile_enabled = true;
          };
          display = {
            compact = false;
            personality = "kawaii";
          };
          agent = {
            max_turns = 60;
            verbose = false;
          };
          skills = {
            # Path inside the container, mounted from ~/skills on the host
            external_dirs = [ "/skills" ];
          };
        };

      };

      # Bind-mount sources must exist before the container is created.
      # Group hermes + setgid so both user01 and the agent can write to ~/hermes.
      systemd.tmpfiles.rules = [
        "d ${userHome}/skills 0750 ${user} ${hermesGroup} - -"
        "d ${userHome}/hermes 2770 ${user} ${hermesGroup} - -"
      ];

      sops.secrets."hermes-env" = {
        sopsFile = ./hermes.yaml;
        restartUnits = [ "hermes-agent.service" ];
      };

      custom.imp.root.directories = [

        "/var/lib/hermes"

      ];
    };

}
