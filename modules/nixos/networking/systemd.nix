{ config, ... }:
{
  # systemd DNS resolver daemon
  services.resolved = {
    enable = true;
    # inherit (config.casa.profiles.graphical) enable;
    settings = {
      Resolve = {
        DNSOverTLS = "true";
        DNSSEC = "allow-downgrade";
        FallbackDNS = [
          "1.1.1.1"
          "1.0.0.1"
          "8.8.8.8"
        ];
        LLMNR = false;
      };
    };
  };
  systemd = {
    # Wait for network interfaces to be online only on servers.
    network.wait-online = {
      enable = config.casa.profiles.server.enable;
      timeout = 45;
    };

    services = {
      # https://github.com/systemd/systemd/blob/e1b45a756f71deac8c1aa9a008bd0dab47f64777/NEWS#L13
      NetworkManager-wait-online.enable = false;

      # disable networkd and resolved from being restarted on configuration changes
      # also prevents failures from services that are restarted instead of stopped
      systemd-networkd.stopIfChanged = false;
      systemd-resolved.stopIfChanged = false;
    };
  };
}
