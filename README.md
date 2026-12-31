# FFXIV Proton-GE

Based on [GloriousEggroll/proton-ge-custom](https://github.com/GloriousEggroll/proton-ge-custom). This fork follows `master`.

I built this for [FFXIV DLSS Forge](https://github.com/amatiramisu/ffxiv-dlss-forge). It lets FFXIV render above your monitor's native resolution and downsamples the result with DSR or DL-DSR. You can switch modes and adjust smoothness in Forge while the game is running.

If you know what you're doing, you could probably get it working with other games too.
Just don't cheat on your wife with this.

## Install

Extract the archive into `~/.local/share/Steam/compatibilitytools.d/`, then select the build in XIVLauncher-RB.

When updating to a newer build in XIVLauncher-RB, click **Clear WINE Prefix** under Settings -> Troubleshooting first. XIVLauncher-RB launches existing prefixes with `runinprefix`, which leaves the previous build's DLLs in place ([XIVLauncher.Core#76](https://github.com/rankynbass/XIVLauncher.Core/issues/76)).

## Use

- Wayland is enabled by default (`PROTON_ENABLE_WAYLAND=1`).
- Set FFXIV to **Borderless Windowed** and pick the DSR/DL-DSR mode and smoothness inside **FFXIV DLSS Forge**.
- **DSR (Gaussian):** linear-light 6x6 separable Gaussian filter (`sRGB -> linear -> filter -> sRGB`) matching NVIDIA's Windows driver, SDR/sRGB swapchains only. Plain SPIR-V compute shader, no external weights required.
- **DL-DSR:** 1.78x and 2.25x only, SDR 8-bit `RGBA8`/`BGRA8` swapchains. Runs NVIDIA's kernels and weights via `VK_NVX_binary_import`. Targets `sm75`, `sm86` (also used for `sm89`), `sm120` and `sm121` (tested on RTX 5070 Ti / `sm120`).

## Environment variables

- `WINE_DSR_FACTORS`: comma-separated area factors (default: NVIDIA's `1.20` to `4.00`; `0` disables).
- `WINE_DSR_SMOOTHNESS`: `0` to `100` smoothness in percent (when not overridden live by Forge).
- `WINE_DLDSR_PATH`: path to extracted DL-DSR assets (auto-detected from `files/share/dldsr` when present).
- `WAYLANDDRV_PRIMARY_MONITOR`: explicit primary monitor override (otherwise follows KDE Plasma or GNOME).

## Patches on top of GE-Proton

- `patches/ffxiv/0001`: DSR and DL-DSR desktop modes above native resolution, downsampled by the Vulkan swapchain, with live control API for Forge.
- `patches/ffxiv/0002`: re-request fullscreen during pending Wayland configures when switching DSR modes in borderless windowed.
- `patches/ffxiv/0003` + `desktop_monitor.py`: KDE Plasma (`kde_output_order_v1`) and GNOME (Mutter D-Bus) primary monitor detection without Steam.

Dynamic base relocation for `.exe` files (Dalamud hook compatibility) is already included upstream in GE-Proton.

## Build

Clone the fork with its submodules:

```sh
git clone --recursive https://github.com/amatiramisu/ffxiv-proton-ge.git
cd ffxiv-proton-ge
```

For DL-DSR, drop an NVIDIA Windows driver installer (`.exe`) or `nvlddmkm.sys` into the repository root. Extraction requires Python 3 and, for `.exe` installers, `7z`. Then run:

```sh
./build.sh
```

The script reuses extracted files in `dldsr-assets/` when no driver is present. With neither a driver nor extracted assets, the build includes Gaussian DSR only. The archive and its `.sha512sum` are written to `build/`.
