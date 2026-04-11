package tui

import (
	"fmt"
	"strings"

	"tspi-overlay-config/engine"
	"tspi-overlay-config/i18n"

	tea "github.com/charmbracelet/bubbletea"
)

// AddOverlayModel is the add new overlay page
type AddOverlayModel struct {
	cfg           *engine.Config
	unregistered  []string
	step          int // 0=select file, 1=input metadata, 2=select group, 3=done
	fileCursor    int
	selectedFile  string
	nameZh        string
	nameEn        string
	descZh        string
	descEn        string
	groupCursor   int
	selectedGroup string
	inputField    int // 0=nameZh, 1=nameEn, 2=descZh, 3=descEn
	inputBuf      string
	done          bool
	err           error
}

func NewAddOverlay(cfg *engine.Config) AddOverlayModel {
	return AddOverlayModel{
		cfg:          cfg,
		unregistered: cfg.DiscoverUnregistered(),
	}
}

func (m AddOverlayModel) Init() tea.Cmd { return nil }

func (m AddOverlayModel) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case registerDoneMsg:
		m.done = true
		m.err = msg.err
		m.step = 3
		return m, nil

	case tea.KeyMsg:
		if msg.String() == "esc" {
			if m.step == 0 || m.done {
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
			m.step--
			return m, nil
		}

		switch m.step {
		case 0:
			return m.updateFileSelect(msg)
		case 1:
			return m.updateInput(msg)
		case 2:
			return m.updateGroupSelect(msg)
		case 3:
			if msg.String() == "enter" {
				return m, func() tea.Msg { return NavigateMsg{Page: PageMainMenu} }
			}
		}
	}
	return m, nil
}

func (m AddOverlayModel) updateFileSelect(msg tea.KeyMsg) (tea.Model, tea.Cmd) {
	switch msg.String() {
	case "up", "k":
		if m.fileCursor > 0 {
			m.fileCursor--
		}
	case "down", "j":
		if m.fileCursor < len(m.unregistered)-1 {
			m.fileCursor++
		}
	case " ", "enter":
		if len(m.unregistered) > 0 {
			m.selectedFile = m.unregistered[m.fileCursor]
			m.step = 1
			m.inputField = 0
			m.inputBuf = ""
		}
	}
	return m, nil
}

func (m AddOverlayModel) updateInput(msg tea.KeyMsg) (tea.Model, tea.Cmd) {
	switch msg.String() {
	case "enter":
		switch m.inputField {
		case 0:
			m.nameZh = m.inputBuf
		case 1:
			m.nameEn = m.inputBuf
		case 2:
			m.descZh = m.inputBuf
		case 3:
			m.descEn = m.inputBuf
			m.step = 2
			m.groupCursor = 0
			return m, nil
		}
		m.inputField++
		m.inputBuf = ""
	case "backspace":
		if len(m.inputBuf) > 0 {
			m.inputBuf = m.inputBuf[:len(m.inputBuf)-1]
		}
	default:
		if len(msg.String()) == 1 || msg.String() == " " {
			m.inputBuf += msg.String()
		}
	}
	return m, nil
}

func (m AddOverlayModel) updateGroupSelect(msg tea.KeyMsg) (tea.Model, tea.Cmd) {
	maxIdx := len(m.cfg.Groups)
	switch msg.String() {
	case "up", "k":
		if m.groupCursor > 0 {
			m.groupCursor--
		}
	case "down", "j":
		if m.groupCursor < maxIdx {
			m.groupCursor++
		}
	case " ", "enter":
		if m.groupCursor == 0 {
			m.selectedGroup = ""
		} else {
			m.selectedGroup = m.cfg.Groups[m.groupCursor-1].ID
		}
		return m, m.doRegister()
	}
	return m, nil
}

type registerDoneMsg struct{ err error }

func (m AddOverlayModel) doRegister() tea.Cmd {
	return func() tea.Msg {
		ov := engine.Overlay{
			Filename: m.selectedFile,
			NameZh:   m.nameZh, NameEn: m.nameEn,
			DescZh: m.descZh, DescEn: m.descEn,
			Group: m.selectedGroup,
		}
		return registerDoneMsg{err: engine.RegisterOverlay(m.cfg, ov)}
	}
}

func (m AddOverlayModel) View() string {
	if len(m.unregistered) == 0 && m.step == 0 {
		return renderPage(
			i18n.T("menu.add_new"),
			"  "+InactiveStyle.Render(i18n.T("add.no_unregistered")),
			"Esc "+i18n.T("menu.exit"),
		)
	}

	switch m.step {
	case 0:
		var lines []string
		for i, f := range m.unregistered {
			lines = append(lines, renderListItem(i == m.fileCursor, "", f, ""))
		}
		return renderPage(
			i18n.T("add.select_file"),
			strings.Join(lines, "\n"),
			i18n.T("hint.navigate"),
		)

	case 1:
		labels := []string{
			i18n.T("add.name_zh"), i18n.T("add.name_en"),
			i18n.T("add.desc_zh"), i18n.T("add.desc_en"),
		}
		values := []string{m.nameZh, m.nameEn, m.descZh, m.descEn}

		var lines []string
		lines = append(lines, fmt.Sprintf("  %s: %s", "File", SelectedItemStyle.Render(m.selectedFile)))
		lines = append(lines, "")
		for i, label := range labels {
			prefix := "  "
			if i == m.inputField {
				prefix = "▸ "
			}
			if i < m.inputField {
				lines = append(lines, fmt.Sprintf("%s%s: %s", prefix, label, values[i]))
			} else if i == m.inputField {
				lines = append(lines, fmt.Sprintf("%s%s: %s_", prefix, SelectedItemStyle.Render(label), m.inputBuf))
			} else {
				lines = append(lines, fmt.Sprintf("%s%s:", prefix, label))
			}
		}
		return renderPage(
			i18n.T("menu.add_new"),
			strings.Join(lines, "\n"),
			"Enter Next  Esc Back",
		)

	case 2:
		var lines []string
		lines = append(lines, renderListItem(m.groupCursor == 0, "", i18n.T("add.no_mutex"), ""))
		for i, g := range m.cfg.Groups {
			name := g.NameZh
			if i18n.GetLang() == i18n.LangEn {
				name = g.NameEn
			}

			lines = append(lines, renderListItem(m.groupCursor == i+1, "", name, ""))
		}
		return renderPage(
			i18n.T("add.select_group"),
			strings.Join(lines, "\n"),
			i18n.T("hint.navigate"),
		)

	case 3:
		if m.err != nil {
			return renderPage("Error",
				"  "+WarningStyle.Render(fmt.Sprintf("%v", m.err)),
				"Enter/Esc "+i18n.T("menu.exit"))
		}
		return renderPage(
			i18n.T("add.done"),
			"  "+ActiveStyle.Render(m.selectedFile),
			"Enter "+i18n.T("menu.exit"),
		)
	}

	return ""
}
