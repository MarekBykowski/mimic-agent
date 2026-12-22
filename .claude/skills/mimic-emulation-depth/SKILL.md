---
name: mimic-emulation-depth
description: How deep the emulation goes, what next
when_to_use: Where each part of the BMW image is cut off from the SoC today (stub, stand-in, our layer on a generic QEMU device, QEMU model of the SoC block) and what the next step deeper would be, like GPIO from PL061 banks to the TLMM model. Use when the user asks how deep the emulation of a subsystem goes, what to emulate next, or plans a deeper-abstraction step.
category: Development
argument-hint: "[SUBSYSTEM]"
allowed-tools: [Bash, Read, Grep]
---

# Emulation depth: where the emulation stops, what comes next

Arguments: $ARGUMENTS (Claude Code fills this in; in Copilot, the words after the skill name) (a subsystem, e.g. `gpio`, `i2c`, `video`, `camera`, `scmi`, `smmu`, `display`, `storage`; nothing: all)

Read-only: read the repositories and logs only. Do not build, change files or try anything: propose
the next step and ask. Never ask for, store or type a password.

## The levels

| Level | Name | The vendor's code | Example |
|---|---|---|---|
| 0 | off | the component does not run (expected FAULT, removed from the boot) | USB, EMAC, PCIe |
| 1 | stub | a stand-in answers its users, does nothing real | `peer/mimic-service-stub.c` for qcpe |
| 2 | stand-in | our own driver or library in place of the vendor's | `video/mimic-vidc.c`, `camera/mimic-cameraconfig.c` |
| 3 | our layer on a generic QEMU device | the vendor's server runs, over our adapter library | GPIO on PL061: `gpio/tlmm_pl061.c` |
| 4 | QEMU model of the SoC block | the vendor's binaries run unchanged, QEMU emulates the registers | GPIO on TLMM: `patches/qemu/0013` |

A deeper level runs more of the vendor's code unchanged and needs less of ours in the image.

## 1. Where it is now

`mimic-agent.sh config` gives `MIMIC_REPO`. In `MIMIC_REPO` and `MIMIC_REPO/vendor/bmw` read:

- `vendor/bmw/<subsystem>/README.md` and the matching dated sections of `vendor/bmw/docs/bring-up.md`
- `vendor/bmw/image/qcboot.build`: what is linked over a vendor binary (`ln -sP /proc/boot/mimic-...`,
  a library kept as `.vendor`), cfg files edited with `sed`, `/diag/...` markers that switch variants
- `vendor/bmw/peer/`, `compat/` (`LD_PRELOAD`), `startup/`: our stand-ins for other VMs, processors
  and SoC blocks
- `patches/qemu/`: the QEMU device models (`git log --oneline -- patches/qemu`)
- the newest boot log (`mimic-agent.sh check`): is the component STARTED or in FAULT
- `git log --oneline -20` in both repositories: a step in progress (e.g. "candidate #1")

## 2. The next level

For the subsystem (or the two or three most promising, with no argument):

- which vendor binary or library would then run unchanged, and which of ours would go
- what QEMU must model: the registers, interrupts and memory the vendor's code uses (from its
  imports, the startup, the device tree, the vendor's own sources if present)
- how to show it works: the component STARTED in `check`, the B2B or host-side test that uses it
- the risk and the size: a patch to QEMU, a startup change, the image variants affected
- if two variants exist (as `bmw.mimic` with PL061 and `bmw-b2b.mimic` with TLMM), which image uses which

## 3. Report

Short, in the user's language:

```
<subsystem>: level <n> <name> - <one line, with the file that shows it>
next: level <n+1> - <what runs unchanged then>; needs <QEMU / startup / image changes>
proof: <how to see it works>
risk: <...>
```

With no argument, a table of all subsystems found, then the recommended next step. Say what was
not checked.
