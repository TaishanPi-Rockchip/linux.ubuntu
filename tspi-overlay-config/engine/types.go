package engine

// Overlay represents metadata for a device tree overlay
type Overlay struct {
	Filename string // dtbo filename, e.g. tspi-3m-dsi-c41409463.dtbo
	Enabled  bool   // whether currently enabled
	NameZh   string // Chinese display name
	NameEn   string // English display name
	DescZh   string // Chinese description
	DescEn   string // English description
	Group    string // mutex group ID, empty means no mutex
}

// Group represents a mutex group definition
type Group struct {
	ID     string
	NameZh string
	NameEn string
	DescZh string
	DescEn string
}

// Config aggregates all configuration data
type Config struct {
	Overlays   []Overlay
	Groups     []Group
	ByFile     map[string]*Overlay // filename -> Overlay
	ByGroup    map[string][]string // groupID -> []filename
	OverlayDir string              // /boot/overlays
	INIPath    string              // /boot/overlays/overlays.ini
	EnvPath    string              // /boot/overlays/.ubootenv
}

// MutexConflict represents a mutex conflict
type MutexConflict struct {
	GroupID   string
	GroupName string
	Files     []string
}

// Change represents a single configuration change
type Change struct {
	Filename string
	Name     string // display name (language-dependent)
	Enable   bool   // true=enable, false=disable
}
