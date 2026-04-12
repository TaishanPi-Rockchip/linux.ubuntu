package main

import (
	"fmt"
	"os"

	"tspi-overlay-config/cmd"
	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"
)

func main() {
	// fix TERM for ADB shell / serial console
	term := os.Getenv("TERM")
	if term == "" || term == "dumb" {
		os.Setenv("TERM", "xterm")
	}

	// check root privileges
	if os.Getuid() != 0 {
		i18n.SetLang(i18n.DetectLang())
		fmt.Fprintln(os.Stderr, i18n.T("error.need_root"))
		os.Exit(1)
	}

	// ensure overlays.ini exists (extract embedded default on first run)
	if err := engine.EnsureConfig(engine.DefaultOverlayDir, DefaultOverlaysINI); err != nil {
		fmt.Fprintf(os.Stderr, "warning: %v\n", err)
	}

	cmd.Execute()
}
