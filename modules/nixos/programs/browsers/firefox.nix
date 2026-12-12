{
  config,
  lib,
  pkgs,
  ...
}:
let
  inherit (lib.lists) singleton;

  cfg = config.casa.profiles.graphical;
in
{
  config = lib.mkIf cfg.enable {
    programs.firefox = {
      enable = true;
      policies = {
        DisablePocket = true;
        DisplayBookmarksToolbar = true;
        DNSOverHTTPS.Enabled = true;
        DontCheckDefaultBrowser = true;
        NoDefaultBookmarks = true;
        OfferToSaveLogins = false;
        PasswordManagerEnable = false;
        SearchEngines = {
          Default = "Kagi";
          Add = [
            {
              Name = "nixpkgs packages";
              URLTemplate = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";
              IconURL = "https://wiki.nixos.org/favicon.ico";
              Alias = "@np";
            }
            {
              Name = "NixOS options";
              URLTemplate = "https://search.nixos.org/options?channel=unstable&query={searchTerms}";
              IconURL = "https://wiki.nixos.org/favicon.ico";
              Alias = "@no";
            }
            {
              Name = "NixOS Wiki";
              URLTemplate = "https://wiki.nixos.org/w/index.php?search={searchTerms}";
              IconURL = "https://wiki.nixos.org/favicon.ico";
              Alias = "@nw";
            }
            {
              Name = "noogle";
              URLTemplate = "https://noogle.dev/q?term={searchTerms}";
              IconURL = "https://noogle.dev/favicon.png";
              Alias = "@ng";
            }
          ];
        };
      };
    };

    hjem.users.frahz = {
      packages = singleton pkgs.firefox;

      xdg.config.files = {
        "mozilla/firefox/profiles.ini" = {
          generator = lib.generators.toINI { };
          value = {
            General = {
              StartWithLastProfile = 1;
              Version = 2;
            };
            Profile0 = {
              Default = 1;
              IsRelative = 1;
              Name = "frahz";
              Path = "frahz";
            };
          };
        };
        "mozilla/firefox/frahz/user.js" = {
          generator = lib.concatMapAttrsStringSep "" (
            name: value: "user_pref(${builtins.toJSON name}, ${builtins.toJSON value});\n"
          );
          value = {
            "app.normandy.enabled" = false;
            "app.normandy.api_url" = "";
            "app.shield.optoutstudies.enabled" = false;
            "browser.discovery.enabled" = false;
            "browser.ping-centre.telemetry" = false;
            "browser.startup.page" = 3;
            "dom.private-attribution.submission.enabled" = false;
            "experiments.enabled" = false;
            "experiments.manifest.uri" = "";
            "experiments.supported" = false;
            "toolkit.coverage.endpoint.base" = "";
            "toolkit.coverage.opt-out" = true;
            "toolkit.legacyUserProfileCustomizations.stylesheets" = true;
            "toolkit.telemetry.archive.enabled" = false;
            "toolkit.telemetry.coverage.opt-out" = true;
            "toolkit.telemetry.enabled" = false;
            "toolkit.telemetry.server" = "data:,";
            "toolkit.telemetry.unified" = false;
          };
        };
        "mozilla/firefox/frahz/chrome/userChrome.css".text = /* css */ ''
          /* Restore the pre-Nova dark palette for tab groups and their address-bar badges. */
          :root {
            --tab-group-blue: light-dark(var(--color-blue-50), oklch(0.83 0.17 260)) !important;
            --tab-group-cyan: light-dark(var(--color-cyan-50), oklch(0.83 0.11 205)) !important;
            --tab-group-gray: light-dark(var(--color-gray-55), #99a6b4) !important;
            --tab-group-green: light-dark(var(--color-green-50), oklch(0.83 0.14 145)) !important;
            --tab-group-orange: light-dark(var(--color-orange-50), oklch(0.86 0.14 50)) !important;
            --tab-group-pink: light-dark(var(--color-pink-50), oklch(0.83 0.14 0)) !important;
            --tab-group-purple: light-dark(var(--color-purple-50), oklch(0.83 0.14 315)) !important;
            --tab-group-red: light-dark(var(--color-red-50), oklch(0.83 0.14 15)) !important;
            --tab-group-yellow: light-dark(var(--color-yellow-50), oklch(0.86 0.14 90)) !important;
          }

          .tab-group-label {
            --tab-group-background-color-hover: var(--tab-group-background-color);
          }

          #tabbrowser-tabs[orient="vertical"]:not([expanded]) .tab-group-label {
            color: transparent !important;
          }
        '';
      };

      xdg.mime-apps.default-applications = {
        "text/html" = singleton "firefox.desktop";
        "x-scheme-handler/about" = singleton "firefox.desktop";
        "x-scheme-handler/ftp" = singleton "firefox.desktop";
        "x-scheme-handler/http" = singleton "firefox.desktop";
        "x-scheme-handler/https" = singleton "firefox.desktop";
        "x-scheme-handler/unknown" = singleton "firefox.desktop";
      };
    };
  };
}
