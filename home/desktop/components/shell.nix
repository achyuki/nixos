{ pkgs, lib, ... }:
{
  home.shell.enableBashIntegration = true;

  xdg.configFile."fish/themes".source = "${pkgs.localPkgs.fish-rose-pine}";
  programs.fish = {
    enable = true;
    functions = {
      fish_greeting = "";
    };
    shellInit = ''
      set -gx LANG en_US.UTF-8
      set -gx LC_MESSAGES en_US.UTF-8
      set -gx NIXPKGS_ALLOW_UNFREE 1
      set -gx IDAPYTHON_VENV_EXECUTABLE ~/.idapro/venv/bin/python3
      test -f ~/.venv/bin/activate.fish && source ~/.venv/bin/activate.fish
    '';
    interactiveShellInit = ''
      fish_config theme choose "Rosé Pine"
      #set -gx GPG_TTY $(tty)
    '';
    plugins = with pkgs.fishPlugins; [
      {
        name = "z";
        src = z.src;
      }
      {
        name = "fzf";
        src = fzf-fish.src;
      }
      {
        name = "autopair";
        src = autopair.src;
      }
      {
        name = "sudope";
        src = plugin-sudope.src;
      }
    ];
  };

  programs.atuin = {
    enable = true;
    enableFishIntegration = true;
  };

  programs.starship = {
    enable = true;
    settings = {
      format = lib.concatStrings [
        "$status"
        "$hostname"
        "$os"
        "$directory"
        "$git_branch"
        "$git_commit"
        "$git_status"
        "$git_state"
        "$cmd_duration"
        "$fill"
        "$username"
        "$time"
        "$line_break"
        "$character"
      ];

      palette = lib.mkForce "monet";

      palettes = {
        monet = {
          primary = "#FFB4AB";
          secondary = "#BFC6DC";
          tertiary = "#C0CBAC";
          surface = "#A59C99";
        };
      };

      status = {
        disabled = false;
        format = "$symbol";
        success_symbol = "[╭](bold surface)";
        symbol = "[╭](bold red)";
      };

      character = {
        disabled = false;
        success_symbol = "[╰➜](bold surface)";
        error_symbol = "[╰➜](bold red)";
      };

      username = {
        disabled = true;
        style_user = "secondary";
        style_root = "secondary";
        format = "[$user]($style)";
        show_always = true;
      };

      hostname = {
        disabled = false;
        ssh_only = true;
        style = "bold surface";
        format = ''[\($hostname\)]($style)'';
      };

      os = {
        disabled = false;
        style = "primary";
        format = " [$symbol ]($style)";
        symbols = {
          AOSC = "";
          Alpine = "";
          Amazon = "";
          Android = "";
          Arch = "󰣇";
          Artix = "󰣇";
          CentOS = "";
          Debian = "󰣚";
          Fedora = "󰣛";
          Gentoo = "󰣨";
          Linux = "󰌽";
          Macos = "󰀵";
          Manjaro = "";
          Mint = "󰣭";
          NixOS = "";
          Raspbian = "󰐿";
          RedHatEnterprise = "󱄛";
          Redhat = "󱄛";
          SUSE = "";
          Ubuntu = "󰕈";
          Windows = "";
        };
      };

      directory = {
        disabled = false;
        style = "bold primary";
        format = "[$path]($style)[$read_only]($style)";
        read_only = "  ";
        truncation_length = 3;
        truncation_symbol = "…/";
        truncate_to_repo = false;
      };

      git_branch = {
        disabled = false;
        symbol = "󰘬 ";
        style = "secondary";
        format = " [$symbol$branch(:$remote_branch)]($style)";
      };

      git_commit = {
        disabled = false;
        style = "tertiary";
        tag_symbol = " ";
      };

      git_state = {
        disabled = false;
        style = "tertiary";
        format = ''[\($state( $progress_current/$progress_total)\)]($style)'';
      };

      git_status = {
        disabled = false;
        style = "tertiary";
      };

      cmd_duration = {
        disabled = false;
        style = "primary";
        format = " [󰪢 $duration]($style)";
        min_time = 3000;
      };

      fill = {
        disabled = false;
        style = "overlay";
        symbol = " ";
      };

      time = {
        disabled = false;
        style = "primary";
        format = " at [  $time]($style)";
        time_format = "%H:%M";
        use_12hr = false;
      };

      package = {
        disabled = true;
      };
    };
  };

  programs.fastfetch = {
    enable = true;
    settings = {
      display = {
        separator = " ";
      };

      modules = [
        "break"
        {
          type = "host";
          key = "HW 󰌢 ";
          keyColor = "#FFB4AB";
        }
        {
          type = "cpu";
          key = "│ ├ ";
          keyColor = "#FFB4AB";
        }
        {
          type = "gpu";
          key = "│ ├󰍹 ";
          keyColor = "#FFB4AB";
        }
        {
          type = "memory";
          key = "│ ├ ";
          keyColor = "#FFB4AB";
        }
        {
          type = "disk";
          key = "└ └󰋊 ";
          keyColor = "#FFB4AB";
        }
        "break"
        {
          type = "os";
          key = "SW  ";
          keyColor = "#BFC6DC";
        }
        {
          type = "kernel";
          key = "│ ├󰌽 ";
          keyColor = "#BFC6DC";
        }
        {
          type = "packages";
          key = "│ ├󰏗 ";
          keyColor = "#BFC6DC";
        }
        {
          type = "uptime";
          key = "│ ├ ";
          keyColor = "#BFC6DC";
        }
        {
          type = "shell";
          key = "│ ├󰞷 ";
          keyColor = "#BFC6DC";
        }
        {
          type = "wm";
          key = "│ ├󱂬 ";
          keyColor = "#C0CBAC";
        }
        {
          type = "wmtheme";
          key = "│ ├󰉦 ";
          keyColor = "#C0CBAC";
        }
        {
          type = "font";
          key = "│ ├ ";
          keyColor = "#C0CBAC";
        }
        {
          type = "terminal";
          key = "└ └󰆍 ";
          keyColor = "#C0CBAC";
        }
        "break"
        {
          type = "colors";
          paddingLeft = 18;
          symbol = "circle";
        }
      ];
    };
  };
}
