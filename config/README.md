# Ubuntu Configuration Structure

This directory contains configuration files for Ubuntu rootfs customization.

## Directory Structure

```
config/
├── package-lists/          # Package lists to install
│   ├── essential.list      # Essential packages (installed first)
│   ├── base.list           # Base system packages
│   └── hardware.list       # Hardware-related packages
├── hooks/                  # Hook scripts
│   └── post-install.sh     # Post-installation hook
└── README.md               # This file
```

## Package Lists

Package list files (*.list) contain one package name per line.
Comments start with `#` and empty lines are ignored.

### Installation Order

1. **essential.list** - Installed first with `--no-install-recommends`
   - Python3 (required by build scripts)
   - systemd, dbus (system core)
   - adduser, passwd, sudo (user management)
   - lsb-release, libcap2-bin (utilities)
   
2. **base.list** - Core system packages
   - GNOME desktop
   - Network tools
   - System utilities
   - Language support

3. **hardware.list** - Hardware acceleration packages
   - GStreamer plugins
   - Camera utilities

### essential.list
Minimal packages required for the build system to function.
These are installed with `--no-install-recommends` to minimize size.

**When to add packages here:**
- Required by chroot-script.sh
- Must be present before other packages
- System won't boot without them

### base.list
Core system packages including:
- GNOME desktop
- Network tools
- System utilities
- Language support

**When to add packages here:**
- User-facing applications
- Desktop environment components
- General utilities

### hardware.list
Hardware acceleration packages from Ubuntu repos.
Note: Rockchip-specific packages (Mali, NPU, etc.) are installed
separately from debian/packages/arm64/.

## Hooks

Hook scripts run at specific points during rootfs build.

### post-install.sh
Runs after all packages are installed (inside chroot).
Configures:
- System services (GDM, systemd targets)
- Network settings
- System capabilities

**Requirements:**
- Must be executable (`chmod +x`)
- Must be a valid bash script
- Exit code 0 = success, non-zero = failure (warning only)

## Usage

These configurations are automatically used by mk-rootfs-noble.sh during build:

1. **Essential Packages**: Read from `config/package-lists/essential.list`
   - Installed first with `--no-install-recommends`
   - Skipped in later package installation phase

2. **Package Lists**: Read from `config/package-lists/*.list`
   - Parsed to remove comments and empty lines
   - Installed via `apt-get install -y --allow-downgrades`
   - Installation continues even if some packages fail

3. **Hooks**: Executed from `config/hooks/*.sh`
   - Run in alphabetical order
   - Must be executable
   - Failures are logged but don't stop the build

## Adding New Packages

### To essential.list (system requirements)
```bash
vim config/package-lists/essential.list
```
Add packages that are:
- Required by build scripts
- System core components
- Must be installed first

### To base.list (user applications)
```bash
vim config/package-lists/base.list
```
Add packages like:
- Desktop applications
- User utilities
- Language packs

### To hardware.list (hardware support)
```bash
vim config/package-lists/hardware.list
```
Add packages for:
- Video codecs
- Camera support
- Hardware acceleration

## Adding New Hooks

1. Create a new hook script:
   ```bash
   vim config/hooks/my-custom-hook.sh
   ```

2. Make it executable:
   ```bash
   chmod +x config/hooks/my-custom-hook.sh
   ```

3. Add your configuration:
   ```bash
   #!/bin/bash
   echo "Running my custom hook"
   # Your commands here
   ```

4. Rebuild to apply changes
