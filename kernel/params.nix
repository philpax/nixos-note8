# Kernel parameters that the hardware needs.
[
  "softlockup_panic=1"
  "panic=5"
  "cma=384M@0x80000000-0xbc000000"
  # No userspace firmware helper exists, so do not wait 60 s for one.
  "sysctl.kernel.firmware_config.ignore_sysfs_fallback=1"
  # Samsung's EL3 monitor hangs the SoC when Linux gates a clock that it uses.
  "clk_ignore_unused"
  "pd_ignore_unused"
]
