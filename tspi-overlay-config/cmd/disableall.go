package cmd

import (
	"fmt"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	"github.com/spf13/cobra"
)

func init() {
	rootCmd.AddCommand(disableAllCmd)
}

var disableAllCmd = &cobra.Command{
	Use:   "disable-all",
	Short: "Disable all overlays",
	RunE: func(cmd *cobra.Command, args []string) error {
		active := cfg.ActiveOverlays()
		if len(active) == 0 {
			fmt.Println(i18n.T("status.none"))
			return nil
		}

		if err := engine.DisableAll(cfg); err != nil {
			return err
		}

		fmt.Println(i18n.T("disabled_all"))
		return nil
	},
}
