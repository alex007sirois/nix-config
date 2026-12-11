{ inputs, ... }:
{
  flake-file.inputs = {
    anthropic-skills = {
      url = "github:anthropics/skills";
      flake = false;
    };
    superpowers = {
      url = "github:obra/superpowers";
      flake = false;
    };
    mattpocock-skills = {
      url = "github:mattpocock/skills";
      flake = false;
    };
  };
  flake.modules.homeManager.terminal =
    { pkgs, ... }:
    {
      programs.opencode = {
        enable = true;
        mutableSettings = true;
        extraPackages = with pkgs; [
          nodejs
          jq
        ];

        cli.theme.name = "stylix";

        settings = {
          mcp.servers.atlassian = {
            type = "remote";
            url = "https://mcp.atlassian.com/v2/mcp";
          };
          permissions = [
            {
              action = "shell";
              resource = "git push *";
              effect = "ask";
            }
          ];
        };

        context = ''
          This machine runs NixOS. Tools that are not installed are available
          through `nix run nixpkgs#<pkg>` or `nix shell nixpkgs#<pkg>`.
          Never install software imperatively.
        '';

        agents = {
          reviewer = ./agents/reviewer.md;
        };

        skills = {
          commit = ./skills/commit;
          pr-review = ./skills/pr-review;
          skill-creator = "${inputs.anthropic-skills}/skills/skill-creator";
          systematic-debugging = "${inputs.superpowers}/skills/systematic-debugging";
          code-review = "${inputs.mattpocock-skills}/skills/engineering/code-review";
        };
      };
    };
}
