package tui

import (
	"fmt"
	"strings"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// StatusViewModel is the current config view page
type StatusViewModel struct {
	cfg *engine.Config
}

func NewStatusView(cfg *engine.Config) StatusViewModel {
	return StatusViewModel{cfg: cfg}
}

func (m StatusViewModel) Init() tea.Cmd { return nil }

func (m StatusViewModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	if msg, ok := msg.(tea.KeyMsg); ok {
		switch msg.String() {
		case "esc", "enter":
			return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
		}
	}
	return m, nil
}

func (m StatusViewModel) View() string {
	active := m.cfg.ActiveOverlays()

	var lines []string
	if len(active) == 0 {
		lines = append(lines, "  "+InactiveStyle.Render(i18n.T("status.none")))
	} else {
		for _, ov := range active {
			name := ov.NameZh
			if i18n.GetLang() == i18n.LangEn {
				name = ov.NameEn
			}
			lines = append(lines, fmt.Sprintf("  %s %s",
				ActiveStyle.Render("●"), name))
			lines = append(lines, fmt.Sprintf("    %s",
				DescStyle.Render(ov.Filename)))
		}
	}

	lines = append(lines, "")
	lines = append(lines, fmt.Sprintf("  %s: %s",
		i18n.T("status.config_file"), DescStyle.Render(m.cfg.INIPath)))

	return renderPage(
		i18n.T("status.active"),
		strings.Join(lines, "\n"),
		"Enter/Esc "+i18n.T("menu.exit"),
	)
}
