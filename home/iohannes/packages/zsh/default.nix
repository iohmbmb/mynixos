{config, ...}:
{
  programs.zsh = {
    enable = true;
    dotDir = "${config.home.homeDirectory}/.config/zsh";
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    shellAliases = {
      ls = "lsd";
      ll = "lsd -l";
      edit = "sudo -e";
      update = "nixos-rebuild switch --flake /home/iohannes/.config/nixos/ --no-reexec --sudo";
      clean-old = "sudo nix-collect-garbage --delete-old";
        unity = "$HOME/.local/bin/unity";
    };

    initContent = ''
      cat ~/.cache/wallust/sequences 2>/dev/null
      neowofetch --kitty ~/Pictures/Wallpapers/Portrait/
      export CHROME_EXECUTABLE=/etc/profiles/per-user/iohannes/bin/chromium
      export ENV_SECRETS=/home/iohannes/Env
      eval "$(fzf --zsh)"
    '';

    history = {
      save = 10000;   
      size = 10000;   
      path = "${config.home.homeDirectory}/.zsh_history";
    };

    oh-my-zsh = {
      enable = true;
      plugins = ["git" "direnv"];
      theme = "refined";
    };
  };
}
