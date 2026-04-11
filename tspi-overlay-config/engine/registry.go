package engine

import (
	"fmt"
	"os"
	"path/filepath"

	"gopkg.in/ini.v1"
)

// RegisterOverlay registers a new overlay into overlays.ini
func RegisterOverlay(cfg *Config, ov Overlay) error {
	f, err := ini.LoadSources(ini.LoadOptions{
		IgnoreInlineComment: true,
	}, cfg.INIPath)
	if err != nil {
		return fmt.Errorf("failed to load overlays.ini: %w", err)
	}

	sec, err := f.NewSection(ov.Filename)
	if err != nil {
		return fmt.Errorf("failed to create section: %w", err)
	}

	sec.Key("enabled").SetValue("false")
	sec.Key("name_zh").SetValue(ov.NameZh)
	sec.Key("name_en").SetValue(ov.NameEn)
	sec.Key("desc_zh").SetValue(ov.DescZh)
	sec.Key("desc_en").SetValue(ov.DescEn)
	if ov.Group != "" {
		sec.Key("group").SetValue(ov.Group)
	}

	return f.SaveTo(cfg.INIPath)
}

// RegisterGroup registers a new mutex group into overlays.ini
func RegisterGroup(cfg *Config, g Group) error {
	f, err := ini.LoadSources(ini.LoadOptions{
		IgnoreInlineComment: true,
	}, cfg.INIPath)
	if err != nil {
		return fmt.Errorf("failed to load overlays.ini: %w", err)
	}

	secName := "group:" + g.ID
	sec, err := f.NewSection(secName)
	if err != nil {
		return fmt.Errorf("failed to create section: %w", err)
	}

	sec.Key("type").SetValue("group")
	sec.Key("name_zh").SetValue(g.NameZh)
	sec.Key("name_en").SetValue(g.NameEn)
	sec.Key("desc_zh").SetValue(g.DescZh)
	sec.Key("desc_en").SetValue(g.DescEn)

	return f.SaveTo(cfg.INIPath)
}

// SetEnabled sets the enabled state of an overlay and syncs .ubootenv
func SetEnabled(cfg *Config, filename string, enabled bool) error {
	ov, ok := cfg.ByFile[filename]
	if !ok {
		return fmt.Errorf("overlay not found: %s", filename)
	}
	ov.Enabled = enabled

	// update the slice element too
	for i := range cfg.Overlays {
		if cfg.Overlays[i].Filename == filename {
			cfg.Overlays[i].Enabled = enabled
			break
		}
	}

	return Save(cfg)
}

// DisableAll disables all overlays and syncs .ubootenv
func DisableAll(cfg *Config) error {
	for i := range cfg.Overlays {
		cfg.Overlays[i].Enabled = false
		if ov, ok := cfg.ByFile[cfg.Overlays[i].Filename]; ok {
			ov.Enabled = false
		}
	}
	return Save(cfg)
}

// ApplyChanges applies a list of changes and syncs .ubootenv
func ApplyChanges(cfg *Config, changes []Change) error {
	for _, c := range changes {
		if ov, ok := cfg.ByFile[c.Filename]; ok {
			ov.Enabled = c.Enable
		}
		for i := range cfg.Overlays {
			if cfg.Overlays[i].Filename == c.Filename {
				cfg.Overlays[i].Enabled = c.Enable
				break
			}
		}
	}
	return Save(cfg)
}

// ValidateDTBO checks the FDT magic number of a dtbo file
func ValidateDTBOFile(overlayDir, filename string) error {
	return ValidateDTBO(filepath.Join(overlayDir, filename))
}

// EnsureConfig ensures overlays.ini exists; extracts embedded default if missing
func EnsureConfig(overlayDir string, defaultINI []byte) error {
	if err := os.MkdirAll(overlayDir, 0755); err != nil {
		return fmt.Errorf("failed to create overlay directory: %w", err)
	}

	iniPath := filepath.Join(overlayDir, DefaultININame)
	if _, err := os.Stat(iniPath); os.IsNotExist(err) {
		if err := os.WriteFile(iniPath, defaultINI, 0644); err != nil {
			return fmt.Errorf("failed to extract overlays.ini: %w", err)
		}
	}

	return nil
}
