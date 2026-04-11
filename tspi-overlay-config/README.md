# TaishanPi-3 Device Tree Overlay Configuration Tool

TUI/CLI tool for managing device tree overlays on TaishanPi-3 (RK3576). Go + [Bubble Tea](https://github.com/charmbracelet/bubbletea), single static binary, zero runtime dependencies.

[中文文档](README_zh.md)

## Architecture

Everything lives in `/boot/overlays/`:

```
/boot/overlays/
├── overlays.ini                    ← single config file (human edits this)
├── .ubootenv                       ← auto-generated (U-Boot reads this)
├── tspi-3m-dsi-c41409463.dtbo
└── tspi-3m-dsi-c42388916.dtbo

/usr/local/bin/
└── tspi-overlay-config             ← the tool
```

`overlays.ini` is the single source of truth — overlay metadata, mutex groups, and enable/disable state all in one INI file:

```ini
[group:dsi-display]
type = group
name_zh = DSI 显示屏
name_en = DSI Display

[tspi-3m-dsi-c41409463.dtbo]
enabled = true
name_zh = 10.1寸 MIPI 屏幕
name_en = 10.1" MIPI Display
desc_zh = LCKFB 10.1寸触摸屏 (800x1280, 4-lane MIPI, GT9xx触控)
desc_en = LCKFB 10.1" Touchscreen (800x1280, 4-lane MIPI, GT9xx Touch)
group = dsi-display
```

The tool reads/writes `overlays.ini`, and auto-generates `.ubootenv` on every save. U-Boot reads `.ubootenv` at boot to load the enabled overlays.

## Build Pipeline

```
 SDK Build
 ─────────
 ① mk-kernel.sh        compiles .dts → .dtbo, copies overlays.ini + *.dtbo to output/
 ② post-dts-overlays.sh  installs to /boot/overlays/, generates .ubootenv from INI
 ③ mk-rootfs-noble.sh    builds tspi-overlay-config, installs to binary/usr/local/bin/
```

## Building

Automatically built during `mk-rootfs-noble.sh`. 

To build manually:

```bash
cd ubuntu/tspi-overlay-config
./scripts/build.sh
```

## Usage

### TUI Mode

```bash
sudo tspi-overlay-config              # language selection first
sudo tspi-overlay-config --lang=zh    # skip language selection
```

### CLI Mode

```bash
sudo tspi-overlay-config list
sudo tspi-overlay-config status
sudo tspi-overlay-config enable  tspi-3m-dsi-c41409463.dtbo
sudo tspi-overlay-config disable tspi-3m-dsi-c41409463.dtbo
sudo tspi-overlay-config disable-all
```

## Adding a New DTBO

### Build-time (SDK developer)

1. Create `.dts` in `kernel-6.1/.../device-tree-overlays/overlays/`
2. Run `./build.sh kernel-6.1` to compile
3. Register in `kernel-6.1/.../device-tree-overlays/overlays.ini` (and `defaults/overlays.ini`):

```ini
[your-overlay.dtbo]
enabled = false
name_zh = 设备名称
name_en = Device Name
desc_zh = 中文描述
desc_en = English description
group =
```

### Runtime (on a running board)

```bash
scp your-overlay.dtbo root@board:/boot/overlays/
sudo tspi-overlay-config    # select "Add New Overlay"
```

## Project Structure

```
tspi-overlay-config/
├── main.go              # entry point
├── embed.go             # go:embed default overlays.ini
├── defaults/
│   └── overlays.ini     # embedded fallback config
├── cmd/                 # CLI commands (root, list, enable, disable, status, disable-all)
├── engine/              # config load/save, mutex check, dtbo validation, .ubootenv sync
├── i18n/                # bilingual strings (zh/en)
├── tui/                 # Bubble Tea pages (lang select, menu, group config, confirm, etc.)
├── scripts/build.sh     # auto-install Go + cross-compile + install
└── Makefile
```
