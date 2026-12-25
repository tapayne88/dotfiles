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
          # Point directly at the persisted location, not the bind-mounted
          # /var/lib/sops-nix view: the activation script (including the
          # initrd pass) runs before the impermanence bind mounts, so a key
          # generated at the normal path would land on the tmpfs /var and
          # vanish at reboot. /persist is mounted early enough to be read and
          # written here. This mirrors the sops-nix README's impermanence note.
          keyFile = "${config.hostSettings.persistenceMountPath}/var/lib/sops-nix/key.txt";
          # Auto-generate the host key on first activation. The first rebuild
          # on a new machine logs an expected decryption failure until the key's
          # public half is enrolled via public/enroll-sops-host.sh.
          generateKey = true;
        };

        # All secret values live in this single YAML file. Consumers that need
        # a specific on-disk format (e.g. the cifs credentials file) read them
        # through sops.templates below instead of a raw secrets file.
        defaultSopsFile = ./secrets/secrets.yaml;

        secrets = {
          # Home Assistant MCP URL token, consumed by opencode via {file:...}
          # substitution in homeModules.ai. Must be readable by the user,
          # unlike the default root-owned 0400.
          "ha-mcp-token".owner = config.hostSettings.username;

          # UniFi Network console API key, read by the unifi-network MCP
          # server that opencode spawns (UNIFI_NETWORK_API_KEY_FILE).
          # User-readable for the same reason as ha-mcp-token.
          "unifi-network-api-key".owner = config.hostSettings.username;

          # TrueNAS credentials. Only consumed by the smb-secrets template;
          # the raw secret files stay root-owned.
          "smb-username" = { };
          "smb-password" = { };
        };

        # cifs expects an exact `username=x\npassword=x` credentials file, not
        # YAML — so render one from the placeholders at boot. Root-owned 0400
        # by default, exactly what the mounts expect.
        templates."smb-secrets".content = ''
          username=${config.sops.placeholder."smb-username"}
          password=${config.sops.placeholder."smb-password"}
        '';
      };
    };
}
