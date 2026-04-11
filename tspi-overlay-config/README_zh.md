# TaishanPi-3 设备树插件配置工具

TUI/CLI 工具，用于管理 TaishanPi-3 (RK3576) 的设备树插件。Go + [Bubble Tea](https://github.com/charmbracelet/bubbletea)，单个静态二进制，零运行时依赖。

[English](README.md)

## 架构

所有文件集中在 `/boot/overlays/`：

```
/boot/overlays/
├── overlays.ini                    ← 唯一配置文件（人类编辑这个）
├── .ubootenv                       ← 自动生成（U-Boot 读这个）
├── tspi-3m-dsi-c41409463.dtbo
└── tspi-3m-dsi-c42388916.dtbo

/usr/local/bin/
└── tspi-overlay-config             ← 工具
```

`overlays.ini` 是唯一的配置源 — overlay 元数据、互斥组、启用状态全在一个 INI 文件里：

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

工具读写 `overlays.ini`，每次保存时自动生成 `.ubootenv`。U-Boot 启动时读取 `.ubootenv` 加载已启用的 overlay。

## 构建流水线

```
 SDK 构建
 ────────
 ① mk-kernel.sh          编译 .dts → .dtbo，复制 overlays.ini + *.dtbo 到 output/
 ② post-dts-overlays.sh  安装到 /boot/overlays/，从 INI 生成 .ubootenv
 ③ mk-rootfs-noble.sh    编译 tspi-overlay-config，安装到 binary/usr/local/bin/
```

## 编译

SDK 构建时由 `mk-rootfs-noble.sh` 自动执行。

手动编译：

```bash
cd ubuntu/tspi-overlay-config
./scripts/build.sh
```

## 使用方法

### TUI 模式

```bash
sudo tspi-overlay-config              # 首先选择语言
sudo tspi-overlay-config --lang=zh    # 跳过语言选择
```

### CLI 模式

```bash
sudo tspi-overlay-config list
sudo tspi-overlay-config status
sudo tspi-overlay-config enable  tspi-3m-dsi-c41409463.dtbo
sudo tspi-overlay-config disable tspi-3m-dsi-c41409463.dtbo
sudo tspi-overlay-config disable-all
```

## 添加新的 DTBO

### 构建时（SDK 开发者）

1. 在 `kernel-6.1/.../device-tree-overlays/overlays/` 下创建 `.dts`
2. 执行 `./build.sh kernel-6.1` 编译
3. 注册到 `kernel-6.1/.../device-tree-overlays/overlays.ini`（同时更新 `defaults/overlays.ini`）：

```ini
[your-overlay.dtbo]
enabled = false
name_zh = 设备名称
name_en = Device Name
desc_zh = 中文描述
desc_en = English description
group =
```

### 运行时（板子上）

```bash
scp your-overlay.dtbo root@board:/boot/overlays/
sudo tspi-overlay-config    # 选择"添加新插件"
```

## 项目结构

```
tspi-overlay-config/
├── main.go              # 入口
├── embed.go             # go:embed 内嵌默认 overlays.ini
├── defaults/
│   └── overlays.ini     # 内嵌回退配置
├── cmd/                 # CLI 命令 (root, list, enable, disable, status, disable-all)
├── engine/              # 配置加载/保存、互斥检查、dtbo 校验、.ubootenv 同步
├── i18n/                # 双语字符串 (zh/en)
├── tui/                 # Bubble Tea 页面 (语言选择、菜单、分组配置、确认等)
├── scripts/build.sh     # 自动安装 Go + 交叉编译 + 安装
└── Makefile
```
