package cmd

import (
	"fmt"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	"github.com/spf13/cobra"
)

func init() {
	rootCmd.AddCommand(disableCmd)
}

var disableCmd = &cobra.Command{
	Use:   "disable <filename.dtbo>",
	Short: "Disable the specified overlay",
	Args:  cobra.ExactArgs(1),
	RunE: func(cmd *cobra.Command, args []string) error {
		filename := args[0]

		ov, ok := cfg.ByFile[filename]
		if !ok {
			return fmt.Errorf(i18n.T("error.not_found"), filename)
		}

		if !ov.Enabled {
			fmt.Printf(i18n.T("error.already_off")+"\n", filename)
			return nil
		}

		if err := engine.SetEnabled(cfg, filename, false); err != nil {
			return err
		}

		name := ov.NameZh
		if i18n.GetLang() == i18n.LangEn {
			name = ov.NameEn
		}
		fmt.Printf("%s: %s (%s)\n", i18n.T("confirm.disable"), name, filename)
		return nil
	},
}
