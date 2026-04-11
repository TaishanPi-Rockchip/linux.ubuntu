package tui

import (
	"fmt"
	"os/exec"
	"strings"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// ConfirmModel is the change confirmation + reboot page
type ConfirmModel struct {
	cfg     *engine.Config
	changes []engine.Change
	cursor  int // before apply: 0=confirm, 1=cancel; after apply: 0=reboot, 1=later
	applied bool
	err     error
}

func NewConfirm(cfg *engine.Config, changes []engine.Change) ConfirmModel {
	return ConfirmModel{cfg: cfg, changes: changes}
}

func (m ConfirmModel) Init() tea.Cmd { return nil }

func (m ConfirmModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case applyDoneMsg:
		m.applied = true
		m.err = msg.err
		if m.err != nil {
			m.cursor = 0
		} else {
			m.cursor = 1 // default to "later" for safety
		}
		return m, nil

	case tea.KeyMsg:
		switch msg.String() {
		case "up", "k":
			if m.cursor > 0 {
				m.cursor--
			}
		case "down", "j":
			if m.cursor < 1 {
				m.cursor++
			}
		case " ", "enter":
			if !m.applied {
				// pre-apply: confirm or cancel
				if m.cursor == 0 {
					return m, m.applyChanges()
				}
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
			// post-apply
			if m.err != nil {
				// error: any action goes back
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
			// success: reboot or exit
			if m.cursor == 0 {
				return m, tea.Sequence(
					tea.Quit,
					func() tea.Msg {
						exec.Command("reboot").Run()
						return nil
					},
				)
			}
			return m, tea.Quit
		case "esc":
			if !m.applied {
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
			return m, tea.Quit
		}
	}
	return m, nil
}

type applyDoneMsg struct{ err error }

func (m ConfirmModel) applyChanges() tea.Cmd {
	return func() tea.Msg {
		err := engine.ApplyChanges(m.cfg, m.changes)
		return applyDoneMsg{err: err}
	}
}

func (m ConfirmModel) View() string {
	if m.applied {
		if m.err != nil {
			return renderPage("Error",
				"  "+WarningStyle.Render(fmt.Sprintf("%v", m.err)),
				"Enter "+i18n.T("menu.exit"))
		}
		// success: show saved message + reboot options
		var lines []string
		lines = append(lines, "  "+ActiveStyle.Render(i18n.T("saved.msg")))
		lines = append(lines, "")
		lines = append(lines, "  "+WarningStyle.Render(i18n.T("reboot.warn")))
		lines = append(lines, "")
		lines = append(lines, renderListItem(m.cursor == 0, "", i18n.T("reboot.now"), ""))
		lines = append(lines, renderListItem(m.cursor == 1, "", i18n.T("reboot.later"), ""))

		return renderPage(
			i18n.T("reboot.ask"),
			strings.Join(lines, "\n"),
			i18n.T("hint.navigate"),
		)
	}

	// pre-apply: show diff + confirm/cancel
	var diff []string
	for _, c := range m.changes {
		if c.Enable {
			diff = append(diff, fmt.Sprintf("  %s %s",
				EnableStyle.Render("+ "+i18n.T("confirm.enable")+":"), c.Name))
		} else {
			diff = append(diff, fmt.Sprintf("  %s %s",
				DisableStyle.Render("- "+i18n.T("confirm.disable")+":"), c.Name))
		}
	}
	diff = append(diff, "")
	diff = append(diff, "  "+DescStyle.Render(i18n.T("confirm.write")))
	diff = append(diff, "")
	diff = append(diff, renderListItem(m.cursor == 0, "", i18n.T("confirm.enable"), ""))
	diff = append(diff, renderListItem(m.cursor == 1, "", i18n.T("menu.exit"), ""))

	return renderPage(
		i18n.T("confirm.title"),
		strings.Join(diff, "\n"),
		i18n.T("hint.navigate"),
	)
}
