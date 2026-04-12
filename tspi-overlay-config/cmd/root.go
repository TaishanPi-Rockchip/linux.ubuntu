package cmd

import (
	"fmt"
	"os"
	"time"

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
		if langFlag != "" {
			switch langFlag {
			case "en":
				i18n.SetLang(i18n.LangEn)
			case "zh":
				i18n.SetLang(i18n.LangZh)
			}
		}

		var err error
		cfg, err = engine.Load(engine.DefaultOverlayDir)
		if err != nil {
			return fmt.Errorf("failed to load config: %w", err)
		}
		return nil
	},
	RunE: func(cmd *cobra.Command, args []string) error {
		skipLangSelect := langFlag != ""
		app := tui.NewApp(cfg, skipLangSelect)

		// set raw mode manually BEFORE creating the program,
		// so that EscReader gets raw input even though bubbletea
		// sees a non-tty io.Reader and won't set raw mode itself.
		fd := int(os.Stdin.Fd())
		restore, err := tui.SetRawMode(fd)
		if err == nil {
			defer restore()
		}

		// wrap stdin with select()-based escape sequence coalescing
		escInput := tui.NewEscReader(os.Stdin, 100*time.Millisecond)

		p := tea.NewProgram(app,
			tea.WithAltScreen(),
			tea.WithInput(escInput),
		)
		_, err = p.Run()
		return err
	},
}

func init() {
	rootCmd.PersistentFlags().StringVar(&langFlag, "lang", "", "language (zh/en), skips language selection in TUI")
}

func Execute() {
	if err := rootCmd.Execute(); err != nil {
		os.Exit(1)
	}
}

func GetConfig() *engine.Config {
	return cfg
}
