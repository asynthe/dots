_: {
  flake.modules.nixos.laptop =
    {
      pkgs,
      ...
    }:
    {
      environment.systemPackages = [ pkgs.acpi ];

      powerManagement.enable = true;
      services.thermald.enable = true;
      # thermald 2.5.13 doesn't know this CPU (6:170:4, Core Ultra) and exits
      # with "Unsupported cpu model or platform"; this lets it past that check.
      services.thermald.ignoreCpuidCheck = true;
      services.auto-cpufreq.enable = false;

      services.upower.enable = true;
      services.power-profiles-daemon.enable = true;

      sys.persist.directories = [ "/var/lib/upower" ];

      services.logind.settings.Login = {
        HandleLidSwitch = "suspend";
        HandleLidSwitchDocked = "ignore";
        HandleLidSwitchExternalPower = "suspend";
      };
    };
}
