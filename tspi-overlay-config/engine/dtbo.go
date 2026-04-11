package engine

import (
	"encoding/binary"
	"fmt"
	"os"
)

const fdtMagic = 0xd00dfeed

// ValidateDTBO checks the FDT magic number of a dtbo file
func ValidateDTBO(path string) error {
	f, err := os.Open(path)
	if err != nil {
		return fmt.Errorf("cannot open file %s: %w", path, err)
	}
	defer f.Close()

	var magic uint32
	if err := binary.Read(f, binary.BigEndian, &magic); err != nil {
		return fmt.Errorf("cannot read file header %s: %w", path, err)
	}

	if magic != fdtMagic {
		return fmt.Errorf("file %s is not a valid dtbo (magic: 0x%08x, expected: 0x%08x)", path, magic, fdtMagic)
	}
	return nil
}
