package tui

import (
	"fmt"
	"strings"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// MainMenuModel is the main menu page
type MainMenuModel struct {
	cfg    *engine.Config
	items  []menuItem
	cursor int
}

type menuItem struct {
	label  string
	badge  string
	action func() tea.Msg
}

func NewMainMenu(cfg *engine.Config) MainMenuModel {
	m := MainMenuModel{cfg: cfg}
	m.buildItems()
	return m
}

func (m *MainMenuModel) buildItems() {
	m.items = nil

	// menu items from mutex groups
	for _, g := range m.cfg.Groups {
		gid := g.ID
		name := g.NameZh
		if i18n.GetLang() == i18n.LangEn {
			name = g.NameEn
		}
		// count enabled in this group
		count := 0
		for _, f := range m.cfg.ByGroup[gid] {
			if ov, ok := m.cfg.ByFile[f]; ok && ov.Enabled {
				count++
			}
		}
		badge := BadgeDisabled.Render("0")
		if count > 0 {
			badge = BadgeEnabled.Render(fmt.Sprintf("%d", count))
		}
		label := fmt.Sprintf("%s %s", i18n.T("menu.configure"), name)
		m.items = append(m.items, menuItem{
			label: label,
			badge: badge,
			action: func() tea.Msg {
				return NavigateMsg{Page: PageGroupConfig, GroupID: gid}
			},
		})
	}

	m.items = append(m.items, menuItem{
		label: i18n.T("menu.view_config"),
		action: func() tea.Msg {
			return NavigateMsg{Page: PageStatusView}
		},
	})

	m.items = append(m.items, menuItem{
		label: i18n.T("menu.add_new"),
		action: func() tea.Msg {
			return NavigateMsg{Page: PageAddOverlay}
		},
	})

	m.items = append(m.items, menuItem{
		label: i18n.T("menu.disable_all"),
		action: func() tea.Msg {
			active := m.cfg.ActiveOverlays()
			if len(active) == 0 {
				return NavigateMsg{Page: PageMainMenu}
			}
			var changes []engine.Change
			for _, ov := range active {
				n := ov.NameZh
				if i18n.GetLang() == i18n.LangEn {
					n = ov.NameEn
				}
				changes = append(changes, engine.Change{
					Filename: ov.Filename, Name: n, Enable: false,
				})
			}
			return NavigateMsg{Page: PageConfirm, Changes: changes}
		},
	})

	m.items = append(m.items, menuItem{
		label: i18n.T("menu.exit"),
		action: func() tea.Msg {
			return tea.Quit()
		},
	})
}

func (m MainMenuModel) Init() tea.Cmd { return nil }

func (m MainMenuModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.KeyMsg:
		switch msg.String() {
		case "up", "k":
			if m.cursor > 0 {
				m.cursor--
			}
		case "down", "j":
			if m.cursor < len(m.items)-1 {
				m.cursor++
			}
		case " ", "enter":
			if m.cursor < len(m.items) {
				action := m.items[m.cursor].action
				return m, func() tea.Msg { return action() }
			}
		case "esc":
			return m, tea.Quit
		}
	}
	return m, nil
}

func (m MainMenuModel) View() string {
	var lines []string
	for i, item := range m.items {
		cursor := "  "
		style := ItemStyle
		if i == m.cursor {
			cursor = "▸ "
			style = SelectedItemStyle
		}
		line := fmt.Sprintf("%s%s", cursor, style.Render(item.label))
		if item.badge != "" {
			line += "  [" + item.badge + "]"
		}
		lines = append(lines, line)
	}

	return renderPage(
		i18n.T("app.title"),
		strings.Join(lines, "\n"),
		i18n.T("hint.navigate"),
	)
}
