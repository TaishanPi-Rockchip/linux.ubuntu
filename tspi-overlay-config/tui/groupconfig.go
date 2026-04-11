package tui

import (
	"fmt"
	"strings"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// GroupConfigModel is the mutex group configuration page (radiolist)
type GroupConfigModel struct {
	cfg      *engine.Config
	groupID  string
	group    *engine.Group
	overlays []engine.Overlay
	cursor   int
	selected int // -1 = disabled, 0~N = overlay index
	original int
}

func NewGroupConfig(cfg *engine.Config, groupID string) GroupConfigModel {
	g := cfg.FindGroup(groupID)
	overlays := cfg.GroupOverlays(groupID)

	selected := -1
	for i, ov := range overlays {
		if ov.Enabled {
			selected = i
			break
		}
	}

	return GroupConfigModel{
		cfg: cfg, groupID: groupID, group: g, overlays: overlays,
		cursor: 0, selected: selected, original: selected,
	}
}

func (m GroupConfigModel) Init() tea.Cmd { return nil }

func (m GroupConfigModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	maxIdx := len(m.overlays) // index 0 = disable option
	switch msg := msg.(type) {
	case tea.KeyMsg:
		switch msg.String() {
		case "up", "k":
			if m.cursor > 0 {
				m.cursor--
			}
		case "down", "j":
			if m.cursor < maxIdx {
				m.cursor++
			}
		case " ":
			if m.cursor == 0 {
				m.selected = -1
			} else {
				m.selected = m.cursor - 1
			}
		case "enter":
			changes := m.computeChanges()
			if len(changes) == 0 {
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
			return m, func() tea.Msg {
				return NavigateMsg{Page: PageConfirm, Changes: changes}
			}
		case "esc":
			return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
		}
	}
	return m, nil
}

func (m GroupConfigModel) computeChanges() []engine.Change {
	var changes []engine.Change
	for i, ov := range m.overlays {
		wasActive := i == m.original
		isActive := i == m.selected
		if wasActive == isActive {
			continue
		}
		n := ov.NameZh
		if i18n.GetLang() == i18n.LangEn {
			n = ov.NameEn
		}
		changes = append(changes, engine.Change{
			Filename: ov.Filename, Name: n, Enable: isActive,
		})
	}
	return changes
}

func (m GroupConfigModel) View() string {
	groupName := m.group.NameZh
	if i18n.GetLang() == i18n.LangEn {
		groupName = m.group.NameEn
	}

	var lines []string

	// disable option
	lines = append(lines, renderRadioItem(
		m.cursor == 0,
		m.selected == -1,
		i18n.T("group.disable"),
		i18n.T("group.disable_desc"),
	))

	// overlay options
	for i, ov := range m.overlays {
		name := ov.NameZh
		desc := ov.DescZh
		if i18n.GetLang() == i18n.LangEn {
			name = ov.NameEn
			desc = ov.DescEn
		}
		// show enabled badge if this is the currently saved selection
		if i == m.original {
			name += fmt.Sprintf("  %s", BadgeEnabled.Render("*"))
		}
		lines = append(lines, renderRadioItem(
			m.cursor == i+1,
			m.selected == i,
			name,
			desc,
		))
	}

	return renderPage(
		groupName,
		strings.Join(lines, "\n"),
		i18n.T("hint.select"),
	)
}
