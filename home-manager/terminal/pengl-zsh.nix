{
  config,
  pkgs,
  ...
}:
{
  programs.zsh = {
    enable = true;
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "colorize"
        "colored-man-pages"
        "command-not-found"
      ];
      theme = "agnoster";
    };
    initContent = ''
      ${builtins.readFile ./powerline-prompt.sh}
      eval $(opam env)
      export PATH="$HOME/.npm-global/bin:$PATH"
      compdef _files trash

      # Word deletion for VTE terminals (ddterm), matching the SendKey remaps
      # in wezterm.lua. VTE sends ^H for Ctrl+Backspace and ^[[3;5~ for
      # Ctrl+Delete; wezterm intercepts both keys, so this is a no-op there.
      bindkey '^H' backward-kill-word
      bindkey '^[[3;5~' kill-word
    '';
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
    options = [
      "--cmd"
      "cd"
    ];
  };

  programs.pay-respects.enable = true;
}
