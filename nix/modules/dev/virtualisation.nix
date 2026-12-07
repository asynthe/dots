_: {
  flake.modules.nixos.virtualisation =
    {
      config,
      lib,
      pkgs,
      ...
    }:
    let
      virsh = "${config.virtualisation.libvirtd.package}/bin/virsh -c qemu:///system";
      # VM bridges: default = NAT to the internet, lab = isolated (see libvirt-lab-network).
      bridges = [
        "virbr0"
        "virbr1"
        "virbr-lab"
      ];
      # No <forward>: VMs on it reach each other and the host's DHCP/DNS, nothing else, and
      # nothing outside reaches them. For targets and malware samples.
      labNetwork = pkgs.writeText "libvirt-lab.xml" ''
        <network>
          <name>lab</name>
          <bridge name="virbr-lab" stp="on" delay="0"/>
          <ip address="10.66.66.1" netmask="255.255.255.0">
            <dhcp>
              <range start="10.66.66.100" end="10.66.66.200"/>
            </dhcp>
          </ip>
        </network>
      '';
    in
    {
      # Not trustedInterfaces: a VM (a vulnerable target, a sample) would reach every port on
      # the host. Only what libvirt's dnsmasq needs to hand out addresses and names.
      networking.firewall.interfaces = lib.genAttrs bridges (_: {
        allowedUDPPorts = [
          53
          67
        ];
        allowedTCPPorts = [ 53 ];
      });
      programs.dconf.enable = true;
      programs.virt-manager.enable = true;
      # No spice-vdagentd/spice-vdagent: that agent belongs inside a guest, not on the host.
      sys.adminGroups = [ "libvirtd" ];
      virtualisation.spiceUSBRedirection.enable = true;
      virtualisation.libvirtd = {
        enable = true;
        qemu.package = pkgs.qemu_kvm;
        qemu.swtpm.enable = true;
      };
      boot.extraModprobeConfig = "options kvm_intel nested=1";

      systemd.services.libvirt-networks-no-autostart = {
        description = "Disable autostart on libvirt networks";
        after = [ "libvirtd.service" ];
        requires = [ "libvirtd.service" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          for net in $(${virsh} net-list --all --name); do
              ${virsh} net-autostart --disable "$net" || true
              ${virsh} net-destroy "$net" || true
          done
        '';
      };

      # Define the isolated lab network once (start it with `virsh net-start lab` or virt-manager).
      systemd.services.libvirt-lab-network = {
        description = "Define the isolated libvirt lab network";
        after = [ "libvirt-networks-no-autostart.service" ];
        requires = [ "libvirtd.service" ];
        wantedBy = [ "multi-user.target" ];
        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
        };
        script = ''
          ${virsh} net-info lab >/dev/null 2>&1 || ${virsh} net-define ${labNetwork}
        '';
      };

      sys.persist.directories = [
        "/var/lib/libvirt"

        {
          directory = "/var/lib/swtpm";
          user = "tss";
          group = "tss";
          mode = "0750";
        }
        {
          directory = "/var/lib/swtpm-localca";
          user = "tss";
          group = "tss";
          mode = "0750";
        }
      ];

      environment.systemPackages = with pkgs; [
        adwaita-icon-theme
        dnsmasq
        spice
        spice-gtk
        spice-protocol
        virt-viewer
        virtio-win
        virtiofsd
        win-spice
      ];
    };
}
