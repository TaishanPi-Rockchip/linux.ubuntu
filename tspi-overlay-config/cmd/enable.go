package cmd

import (
	"fmt"
	"path/filepath"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	"github.com/spf13/cobra"
)

func init() {
	rootCmd.AddCommand(enableCmd)
}

var enableCmd = &cobra.Command{
	Use:   "enable <filename.dtbo>",
	Short: "Enable the specified overlay",
	Args:  cobra.ExactArgs(1),
	RunE: func(cmd *cobra.Command, args []string) error {
		filename := args[0]

		ov, ok := cfg.ByFile[filename]
		if !ok {
			return fmt.Errorf(i18n.T("error.not_found"), filename)
		}

		if ov.Enabled {
			fmt.Printf(i18n.T("error.already_on")+"\n", filename)
			return nil
		}

		// validate dtbo file
		dtboPath := filepath.Join(cfg.OverlayDir, filename)
		if err := engine.ValidateDTBO(dtboPath); err != nil {
			return err
		}

		// if same group, disable others first
		if ov.Group != "" {
			for i := range cfg.Overlays {
				o := &cfg.Overlays[i]
				if o.Group == ov.Group && o.Filename != filename && o.Enabled {
					o.Enabled = false
					if p, ok := cfg.ByFile[o.Filename]; ok {
						p.Enabled = false
					}
				}
			}
		}

		// mutex check
		if err := engine.SetEnabled(cfg, filename, true); err != nil {
			return err
		}

		name := ov.NameZh
		if i18n.GetLang() == i18n.LangEn {
			name = ov.NameEn
		}
		fmt.Printf("%s: %s (%s)\n", i18n.T("confirm.enable"), name, filename)
		return nil
	},
}
