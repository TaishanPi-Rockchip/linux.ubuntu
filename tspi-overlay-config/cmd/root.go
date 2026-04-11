package cmd

import (
	"fmt"
	"os"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"
	"tspi-overlay-config/tui"

	tea "github.com/charmbracelet/bubbletea"
	"github.com/spf13/cobra"
)

var (
	langFlag string
	cfg      *engine.Config
)

var rootCmd = &cobra.Command{
	Use:     "tspi-overlay-config",
	Short:   "TaishanPi-3 Device Tree Overlay Configuration Tool",
	Version: "2.0.0",
	PersistentPreRunE: func(cmd *cobra.Command, args []string) error {
		// set language from --lang flag (CLI mode)
		if langFlag != "" {
			switch langFlag {
			case "en":
				i18n.SetLang(i18n.LangEn)
			case "zh":
				i18n.SetLang(i18n.LangZh)
			}
		}

		// load config from overlays.ini
		var err error
		cfg, err = engine.Load(engine.DefaultOverlayDir)
		if err != nil {
			return fmt.Errorf("failed to load config: %w", err)
		}
		return nil
	},
	RunE: func(cmd *cobra.Command, args []string) error {
		// if --lang is set, skip language selection page
		skipLangSelect := langFlag != ""
		app := tui.NewApp(cfg, skipLangSelect)
		p := tea.NewProgram(app, tea.WithAltScreen())
		_, err := p.Run()
		return err
	},
}

func init() {
	rootCmd.PersistentFlags().StringVar(&langFlag, "lang", "", "language (zh/en), skips language selection in TUI")
}

// Execute runs the root command
func Execute() {
	if err := rootCmd.Execute(); err != nil {
		os.Exit(1)
	}
}

// GetConfig returns the loaded config
func GetConfig() *engine.Config {
	return cfg
}
