package main

import (
	_ "embed"
)

//go:embed defaults/overlays.ini
var DefaultOverlaysINI []byte
