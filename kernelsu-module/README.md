# Astralis LMKD Configuration (KernelSU)

Standalone KernelSU module for Astralis on merlin / MT6768.

## Installation

1. Create a ZIP whose root contains the contents of this directory (not the directory itself).
2. Install that ZIP from KernelSU Manager.
3. Reboot and inspect the `Astralis-LMKD` log tag.

## Behavior

- `system.prop` supplies the three `persist.device_config.lmkd_native.*` properties.
- KernelSU loads `system.prop` through `resetprop -n` during its post-fs-data flow.
- `service.sh` runs in late_start, waits up to 30 seconds for LMKD, then sets `lmkd.reinit=1`.
- No `system/` overlay, init.rc injection, daemon, or kernel sysfs modification is used.

## Expected values

- `swap_free_low_percentage=10`
- `psi_partial_stall_ms=700`
- `psi_complete_stall_ms=1000`

The module reports the effective property values to logcat under `Astralis-LMKD`.
