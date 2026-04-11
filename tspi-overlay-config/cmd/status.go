package cmd

import (
	"fmt"

	"tspi-overlay-config/i18n"

	"github.com/spf13/cobra"
)

func init() {
	rootCmd.AddCommand(statusCmd)
}

var statusCmd = &cobra.Command{
	Use:   "status",
	Short: "查看当前已启用的 overlay",
	RunE: func(cmd *cobra.Command, args []string) error {
		active := cfg.ActiveOverlays()
		if len(active) == 0 {
			fmt.Println(i18n.T("status.none"))
			return nil
		}

		fmt.Println(i18n.T("status.active"))
		for _, ov := range active {
			name := ov.NameZh
			if i18n.GetLang() == i18n.LangEn {
				name = ov.NameEn
			}
			fmt.Printf("  ● %s (%s)\n", name, ov.Filename)
		}
		fmt.Printf("\n%s: %s\n", i18n.T("status.config_file"), cfg.EnvPath)
		return nil
	},
}
