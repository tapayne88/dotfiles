{
  flake.homeModules.ai = {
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
          home-assistant = {
            type = "remote";
            url = "http://192.168.1.242:9584/private_{file:/run/secrets/ha-mcp-token}";
            enabled = true;
          };
        };
      };
    };
  };
}
