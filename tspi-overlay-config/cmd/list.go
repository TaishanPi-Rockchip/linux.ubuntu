package cmd

import (
	"encoding/json"
	"fmt"
	"os"

	"github.com/spf13/cobra"
)

func init() {
	rootCmd.AddCommand(listCmd)
}

var listCmd = &cobra.Command{
	Use:   "list",
	Short: "List all registered overlays",
	RunE: func(cmd *cobra.Command, args []string) error {
		type overlayInfo struct {
			Filename string `json:"filename"`
			NameZh   string `json:"name_zh"`
			NameEn   string `json:"name_en"`
			Group    string `json:"group,omitempty"`
			Active   bool   `json:"active"`
		}

		var items []overlayInfo
		for _, ov := range cfg.Overlays {
			items = append(items, overlayInfo{
				Filename: ov.Filename,
				NameZh:   ov.NameZh,
				NameEn:   ov.NameEn,
				Group:    ov.Group,
				Active:   ov.Enabled,
			})
		}

		enc := json.NewEncoder(os.Stdout)
		enc.SetIndent("", "  ")
		if err := enc.Encode(items); err != nil {
			return fmt.Errorf("JSON 编码失败: %w", err)
		}
		return nil
	},
}
