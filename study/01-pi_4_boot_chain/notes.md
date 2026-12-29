# Day 01 notes — Pi 4 boot chain

Dates: 2026-12-28 · Host: Ubuntu 26.04, Pi 4B v1.5, kernel 6.18.70-v8+, toolchain crossbuild-essential-arm64

## Theory

### Boot chain components (from plan.md)

The Pi 4B boot sequence follows this path:

**ROM** → **SPI EEPROM bootloader** → **start4.elf** → **config.txt** → **DTB and overlays** → **kernel8.img** → **initramfs or rootfs** → **systemd**

Each stage loads the next:

1. **ROM** — burned into the SoC at manufacture. Cannot be changed. Reads the SPI EEPROM.
2. **SPI EEPROM bootloader** — first programmable stage. Initializes DRAM, loads `start4.elf` from the FAT partition.
3. **start4.elf** — GPU firmware. Parses `config.txt`, applies device tree overlays, loads the kernel.
4. **config.txt** — firmware configuration: UART enable, memory split, audio on/off, overclocking, device tree overlays.
5. **DTB (Device Tree Blob) and overlays** — describes hardware to Linux. Overlays modify the base device tree for add-on boards or feature changes.
6. **kernel8.img** — the Linux kernel itself (64-bit ARM). Mounted as rootfs or loaded via initramfs.
7. **initramfs or rootfs** — initial filesystem. Contains `/init` or hands off to the real root.
8. **systemd** — PID 1, starts services, mounts filesystems, brings up the system.

### Secure boot vs non-secure boot control flow

**Non-secure boot (default):**

```
ROM (no fuse check)
  ↓
SPI EEPROM (unverified)
  ↓
start4.elf (unverified)
  ↓
kernel8.img (unverified)
  ↓
rootfs (no signature check)
```

Every stage trusts the next without verification. If an attacker replaces a file on the SD card, the Pi will boot it. This is fast, flexible, and suitable for development.

**Secure boot (OTP fuse set):**

```
ROM (checks OTP fuse)
  ↓ (fuse set → verify signatures)
SPI EEPROM (signature verified)
  ↓
start4.elf (signature verified)
  ↓
kernel8.img (signature verified)
  ↓
rootfs (signature verified, or dm-verity)
```

The ROM checks the OTP fuse on every boot. If the fuse is set:
- The ROM refuses to boot unsigned firmware.
- The EEPROM bootloader verifies signatures of `start4.elf` / `bootcode.bin`.
- The firmware verifies the kernel signature before loading it.
- Failure = no boot. No debug output unless `BOOT_UART=1` is enabled (which itself is disabled when secure boot is active).

**Key differences:**

| Aspect | Non-secure | Secure |
|---|---|---|
| OTP fuse | Not set | Set (permanent, one-time) |
| Signature verification | None | ROM → EEPROM → firmware → kernel |
| Failure mode | Boots anything | Refuses to boot if any signature fails |
| Flexibility | Easy to modify, test | Requires signing every image |
| Use case | Development, prototyping | Production, tamper-resistant deployment |

### Why Pi OS uses systemd and AOSP uses init

**Pi OS (Raspberry Pi OS) uses systemd** because:
- It's a full desktop/server Linux distribution, similar to Ubuntu or Fedora.
- systemd provides service management, dependency resolution, logging (journald), socket activation, and cgroup management — all standard for modern Linux distributions.
- The Raspberry Pi Foundation targets general-purpose computing, so they use the same userspace as other ARM Linux distros (Debian-based).
- systemd handles complex boot ordering, parallel service startup, and runtime monitoring out of the box.

**AOSP (Android Open Source Project) uses init** because:
- Android's init is a minimal, purpose-built system for embedded/mobile devices.
- Android has its own service model (Zygote, Binder IPC, SurfaceFlinger) that doesn't map cleanly to systemd's unit files.
- init.rc scripts are simpler, faster, and tailored to Android's boot sequence (mount partitions, start Zygote, launch system server).
- Android targets resource-constrained devices (phones, embedded systems) where systemd's overhead is unnecessary.
- Android's init is integrated with SELinux, property service, and vold (volume daemon) — components that don't exist on Pi OS.

**Historical context:** Android's init predates systemd's adoption on most Linux distributions. Android forked from Linux in 2008, before systemd became mainstream. They kept init because it worked, was lightweight, and fit their architecture.

## Pitfalls

(None encountered today — reading the plan and discussing secure boot.)

## Questions & Answers

**Q: Why doesn't the Pi 4B have a hardware secure enclave like Apple's Secure Enclave?**
A: The Pi 4B uses the RP1 southbridge chip (or on-SoC bootloader on older revisions) for secure boot, but it's not a dedicated security processor like Apple's Secure Enclave. The RP1 can enforce signature verification, but it doesn't have isolated key storage or tamper detection at the same level as a dedicated security chip. For high-security applications, you'd need an external TPM or HSM.

**Q: Can I enable secure boot on a Pi 4B I've already been using?**
A: Yes, but it's a one-way operation. Once you set the OTP fuse, it cannot be undone. If you set the wrong key or brick the device, it's permanently bricked for secure boot purposes. Test thoroughly on a spare device first.

**Q: What's the difference between secure boot and dm-verity?**
A: Secure boot verifies the chain of trust from ROM to kernel (bootloader, firmware, kernel signature). dm-verity verifies the root filesystem at runtime — it checks that filesystem blocks haven't been tampered with. They're complementary: secure boot ensures the kernel is trusted, dm-verity ensures the rootfs is trusted. You can use both together for a complete trust chain.

**Q: Why does Pi OS use systemd instead of a simpler init?**
A: systemd provides service management, dependency resolution, logging, socket activation, and cgroup management — all standard for modern Linux distributions. The Raspberry Pi Foundation targets general-purpose computing, so they use the same userspace as other ARM Linux distros (Debian-based). systemd handles complex boot ordering, parallel service startup, and runtime monitoring out of the box.

## Practices

- Ordered a CP2102 USB-to-TTL serial cable (Amazon B0HM3B8FQS, 2-pack, 3.3 V communication level, 2.54 mm Dupont ends, 1 m). Wiring for the Pi 4B console: black GND → physical pin 6, white RXD → physical pin 8 (GPIO 14 TXD), green TXD → physical pin 10 (GPIO 15 RXD), red 5 V left unconnected. Ubuntu exposes it as `/dev/ttyUSB0`; capture with `screen /dev/ttyUSB0 115200`.
- (Pending) Capture a serial boot log with `EEPROM BOOT_UART=1` and `enable_uart=1`, and annotate each handoff.

## Gates passed

- **Done when: "You can say which component read each file"** — Status: pending. This requires capturing the serial boot log and annotating the handoffs, which hasn't been done yet.

## Close-out

(None — Day 01 is incomplete. Close-out will be written after the practice is done.)