{
  flake.nixosModules.secrets =
    { config, ... }:
    {
      # sops-nix requires the decryption key to live in a persisted directory,
      # loaded early enough during boot. This lands beside /var/lib/tailscale
      # and /var/lib/iwd in the impermanence config.
      environment.persistence."${config.hostSettings.persistenceMountPath}".directories = [
        "/var/lib/sops-nix"
      ];

      sops = {
        age = {
          keyFile = "/var/lib/sops-nix/key.txt";
          # Auto-generate the host key on first activation. The first rebuild on
          # a new machine logs an expected decryption failure until the key's
          # public half is enrolled via public/enroll-sops-host.sh.
          generateKey = true;
        };

        defaultSopsFile = ./secrets/secrets.yaml;

        secrets."ha-mcp-token" = {
          # Home Assistant MCP URL token, consumed by opencode via {file:...}
          # substitution in homeModules.ai. Must be readable by the user,
          # unlike the default root-owned 0400.
          owner = config.hostSettings.username;
        };

        secrets."smb-secrets" = {
          # cifs credentials file (username=/password=) for the TrueNAS mounts.
          # Binary format preserves the exact file content; root-only access is
          # exactly what the mounts expect.
          sopsFile = ./secrets/smb-secrets;
          format = "binary";
        };
      };
    };
}
