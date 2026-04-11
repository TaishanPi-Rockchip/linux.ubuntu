package tui

import (
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// LangSelectModel is the language selection page
type LangSelectModel struct {
	cursor int
}

func NewLangSelect() LangSelectModel {
	return LangSelectModel{cursor: 0}
}

func (m LangSelectModel) Init() tea.Cmd { return nil }

func (m LangSelectModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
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
			if m.cursor == 0 {
				i18n.SetLang(i18n.LangZh)
			} else {
				i18n.SetLang(i18n.LangEn)
			}
			return m, func() tea.Msg {
				return NavigateMsg{Page: PageMainMenu}
			}
		case "esc":
			return m, tea.Quit
		}
	}
	return m, nil
}

func (m LangSelectModel) View() string {
	var content string
	content += renderListItem(m.cursor == 0, "", "简体中文", "使用中文界面")
	content += "\n"
	content += renderListItem(m.cursor == 1, "", "English", "Use English interface")

	return renderPage(
		"Select Language / 选择语言",
		content,
		"↑↓ Move  Enter Select  Esc Quit",
	)
}
