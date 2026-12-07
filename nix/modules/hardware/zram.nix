_: {
  flake.modules.nixos.zram = _: {
    zramSwap = {
      enable = true;
      algorithm = "zstd";
      memoryPercent = 50;
      priority = 100;
    };

    # zram-only swap: swap early and read a single page per fault, which is what
    # zram wants (Fedora's zram-generator defaults). The stock 60/3 trades zram
    # compression for disk-oriented batching that doesn't exist here.
    boot.kernel.sysctl = {
      "vm.swappiness" = 180;
      "vm.page-cluster" = 0;
    };
  };
}
