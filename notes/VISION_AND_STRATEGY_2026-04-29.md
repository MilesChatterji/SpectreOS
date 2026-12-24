# SpectreOS Vision & Strategy
**Date:** 2026-04-29  
**Context:** Strategic review conversation covering project identity, roadmap sequencing, and tooling decisions.

---

## Project Identity

SpectreOS is an opinionated NixOS derivative in the spirit of Garuda Linux's relationship to Arch. It does not need its own package repositories to earn this label. What earns it:

- A custom installer that produces a SpectreOS experience
- Original UI work via a Noctalia fork/contribution
- A GUI updater that abstracts NixOS complexity
- Coherent branding, philosophy, and target audience
- Original hardware integration work (ambient light, DialPad, GPU offload)

**The label is earned at the installer milestone.** Until someone who isn't the developer can install it, it is a sophisticated personal configuration with a name and a vision.

---

## Target Audience

People who want the power of NixOS but are turned off by the from-scratch learning curve. SpectreOS gives them a curated, working starting point that is designed to be *read and learned from* — surfacing NixOS's complexity in a structured way rather than hiding it. Focus areas: aesthetics, privacy, and creativity.

Users can swap to GNOME, remove Noctalia, or modify anything declaratively at will. Modularity is a feature, not an afterthought — and NixOS makes this stronger here than it could be on any other base.

---

## Roadmap Sequencing Decisions

### 1. Barebones Installer First
Ship the installer before the GUI updater and polished Noctalia widgets. It earns the label early and is the most effective recruiting tool for contributors. People contribute to things they can install, not configs they have to manually apply.

### 2. iGPU-Only for v1
- Simpler hardware detection logic
- Testable inside VMs on the same machine
- Covers the vast majority of modern laptops
- NVIDIA dGPU support added in a subsequent release

### 3. Noctalia Strategy
Attempt upstream PR contribution first (power management, auto-brightness, keyboard backlight widgets). If maintainers accept and maintain it — ideal. If not, maintain a fork with an automated patch-on-release workflow (`git format-patch` / `git am`) so each new Noctalia release requires minimal manual effort to rebase SpectreOS changes onto.

### 4. Installer + GUI Updater Developed Together
Not the same tool, but developed in parallel. The updater abstracts `nixos-rebuild switch` and `home-manager switch` behind a GUI — a meaningful differentiator for the target audience.

---

## Release Model: LTS-Anchored Rolling *(added 2026-12-23)*

**Decision.** SpectreOS releases are built around LTS kernel releases. The kernel series (currently **7.3 LTS**, projected EOL Oct 2028) and NVIDIA's stable driver branch form a dependable hardware platform. Everything else rolls on `nixos-unstable`. The result is a dependable rolling release: a stable hardware platform with nearly the newest vendor software.

**Why.**
- `nixos-unstable` is not bleeding edge. Packaging trails vendor releases. Example: DaVinci Resolve Studio 21.2.2 had been out for some time while unstable still shipped 21.2.1. Vendor code reaching users has already been battle-tested upstream.
- The channel only advances after NixOS's automated tests pass, so it is nixpkgs' *tested* tip, not raw `master`.
- In 2026, real breakage came from two sources. (1) Kernel/NVIDIA series changes: the 7.0.9 MSI IRQ regression, the 7.2 strncpy build failure and 7.2's EOL. The LTS pin removes this class. (2) nixpkgs churn: packages removed or renamed and mixed snapshots. These surface as config conflicts at build time, not as buggy apps.
- Rolling delivers changes in small daily pieces instead of a six-monthly stable-to-stable migration.

**Moving kernels is deliberate, never forced by EOL.** Triggers: hardware that needs a newer kernel, a feature worth having (7.x memory management was the reason to leave 6.x), a fix that exists only upstream, or the next LTS (likely around late 2027). On NixOS, trying a newer kernel is one line and is reversible through generations.

**Proposed refinements for the public release (not yet decided):**
1. **Curated rolling snapshot.** Users track a pinned nixpkgs revision (`flake.lock`) that SpectreOS advances after testing on reference hardware and the iGPU VM, perhaps every 1–2 weeks, instead of live `nixos-unstable`. This keeps nixpkgs churn from reaching non-technical users as "update failed", and keeps the GUI updater's build-first stage as a safety net rather than the main defence. Cost: a sustainable snapshot-bump cadence on the maintainer.
   *Maintainer view (2026-12-23):* this is the intended behaviour anyway. Installs are based on the SpectreOS git config, so they update only when the repo does. **Caveat:** that holds only once the repo pins nixpkgs via `flake.lock`. With channels, an installed system's own `nixos-unstable` channel pulls that day's unstable whenever its updater runs, whatever the repo contains. So the flake conversion is what makes this release model work for other people's machines.
   *Audience fit:* Windows/Linux migrants get the LTS-anchored default and never need to touch the kernel. Advanced users get a finished system in about an hour and can override the kernel, channel or anything else themselves, so refinement 2 is a nicety, not a requirement.
2. **Per-host kernel choice, defaulting to LTS.** Newer customer hardware may need a newer series in the LTS's second year, so `hosts/<name>` should be able to override it.
3. **NVIDIA branch selection by hardware detection.** `nvidiaPackages.stable` moves to new major branches independently of the kernel, and new branches drop older GPUs, which then need a legacy branch. Applies from the NVIDIA release onward, since v1 is iGPU-only.
4. **home-manager pinned with the same snapshot**, so system and user packages share one revision.

---

## VM Testing Strategy

Test the installer inside QEMU/KVM VMs on the same machine before touching real hardware. This gives three things at once:

1. Installer validation in a controlled environment
2. Virtualization capability proven as a SpectreOS feature (relevant to the creative/developer audience)
3. A natural risk progression: iGPU VM → NVIDIA VM (VFIO passthrough) → real dedicated hardware

NixOS's declarative nature makes this loop fast — blow away the VM, re-test from scratch, no ambiguous state.

---

## Tooling Decisions

### Hypervisor: virt-manager / QEMU / KVM
Chosen over VMware Workstation for the following reasons:
- KVM is in-kernel — no proprietary kernel modules to maintain. On kernel 7.0, VMware Workstation modules are likely not available.
- Performance is near-native for this use case (virtio drivers, KVM CPU acceleration)
- VFIO GPU passthrough is the better story for future NVIDIA VM testing
- No Windows VMs needed — the one area where Workstation has an edge is irrelevant here

### Windows Strategy
Cloud-delivered Windows (subscribe, connect via app, cancel anytime) rather than local VMs. Better performance on optimized cloud hardware, no licensing overhead, no storage/RAM cost on the local machine. Aligns with the SpectreOS philosophy of keeping the local environment clean and Linux-native.

---

## Summary

SpectreOS has a coherent identity, a defined audience, and a clear path to earning the derivative OS label. The remaining work is execution. The installer is the priority milestone — ship it barebones, get users on it, build a contributor base from there.
