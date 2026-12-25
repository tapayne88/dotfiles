{
  flake.homeModules.ai =
    {
      lib,
      pkgs,
      ...
    }:
    {
      programs.opencode = {
        enable = true;
        cli = {
          keybinds = {
            leader = "ctrl+q";
            "app.exit" = "ctrl+c,<leader>q";
            "session.page.up" = "ctrl+y";
            "session.page.down" = "ctrl+e";
            "session.half.page.up" = "ctrl+u";
            "session.half.page.down" = "ctrl+d";
          };
          session = {
            sidebar = "hide";
          };
          tabs = {
            mode = "off";
          };
          # TODO: Remove once stylix has been updated
          theme = {
            name = "stylix";
            mode = "system";
          };
        };
        mutableSettings = true;
        settings = {
          model = "opencode/glm-5.3";
          mcp = {
            servers = {
              home-assistant = {
                type = "remote";
                url = "http://192.168.1.242:9584/private_{file:/run/secrets/ha-mcp-token}";
                enabled = true;
              };

              unifi-network = {
                type = "local";
                command = [
                  (lib.getExe' pkgs.uv "uvx")
                  "--python"
                  (lib.getExe pkgs.python3)
                  "unifi-network-mcp@latest"
                ];
                # The first launch still downloads the package and its
                # dependencies, which can outlast the 30s default.
                timeout.startup = 120000;
                # One shared server across projects also keeps UniFi's write
                # gate global: it serializes confirmed writes per process.
                cwd = "~";
                pool = true;
                environment = {
                  UNIFI_NETWORK_HOST = "192.168.1.1";
                  UNIFI_NETWORK_API_KEY_FILE = "/run/secrets/unifi-network-api-key";
                  # Mutations preview first and the confirmation must carry
                  # that preview's token. Destructive tools (deleting
                  # backups, forgetting clients) stay gated off by default.
                  UNIFI_NETWORK_TOOL_PERMISSION_MODE = "confirm";
                  UNIFI_NETWORK_REQUIRE_PREVIEW_TOKEN = "true";
                };
              };
            };
          };

          permissions = [
            # UniFi: inventory reads flow without prompts; anything that can
            # change the network asks first in the TUI. Last matching rule
            # wins, so the allows sit after the catch-all ask.
            {
              action = "unifi-network_*";
              resource = "*";
              effect = "ask";
            }
            {
              action = "unifi-network_unifi_read";
              resource = "*";
              effect = "allow";
            }
            {
              action = "unifi-network_unifi_tool_index";
              resource = "*";
              effect = "allow";
            }
            {
              action = "unifi-network_unifi_setup_status";
              resource = "*";
              effect = "allow";
            }
            {
              action = "unifi-network_unifi_get_client_details";
              resource = "*";
              effect = "allow";
            }
            {
              action = "unifi-network_unifi_get_incident_evidence";
              resource = "*";
              effect = "allow";
            }
          ];
        };
      };
    };
}
