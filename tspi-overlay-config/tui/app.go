package tui

import (
	"tspi-overlay-config/engine"

	tea "github.com/charmbracelet/bubbletea"
)

// Page enumerates TUI pages
type Page int

const (
	PageLangSelect Page = iota
	PageMainMenu
	PageGroupConfig
	PageStatusView
	PageConfirm
	PageAddOverlay
)

// NavigateMsg is a page navigation message
type NavigateMsg struct {
	Page    Page
	GroupID string          // used by PageGroupConfig
	Changes []engine.Change // used by PageConfirm
}

// App is the top-level application model
type App struct {
	cfg        *engine.Config
	page       Page
	langSelect LangSelectModel
	mainMenu   MainMenuModel
	groupCfg   GroupConfigModel
	statusView StatusViewModel
	confirm    ConfirmModel
	addOverlay AddOverlayModel
	width      int
	height     int
	quitting   bool
}

// NewApp creates the application
func NewApp(cfg *engine.Config, skipLangSelect bool) App {
	startPage := PageLangSelect
	if skipLangSelect {
		startPage = PageMainMenu
	}
	return App{
		cfg:        cfg,
		page:       startPage,
		langSelect: NewLangSelect(),
		mainMenu:   NewMainMenu(cfg),
		statusView: NewStatusView(cfg),
	}
}

func (a App) Init() tea.Cmd { return nil }

func (a App) Update(msg tea.Msg) (tea.Model, tea.Cmd) {
	switch msg := msg.(type) {
	case tea.WindowSizeMsg:
		a.width = msg.Width
		a.height = msg.Height
		return a, nil

	case tea.KeyMsg:
		if msg.String() == "ctrl+c" {
			a.quitting = true
			return a, tea.Quit
		}

	case NavigateMsg:
		a.page = msg.Page
		switch msg.Page {
		case PageMainMenu:
			newCfg, err := engine.Load(a.cfg.OverlayDir)
			if err == nil {
				a.cfg = newCfg
			}
			a.mainMenu = NewMainMenu(a.cfg)
		case PageGroupConfig:
			a.groupCfg = NewGroupConfig(a.cfg, msg.GroupID)
		case PageConfirm:
			a.confirm = NewConfirm(a.cfg, msg.Changes)
		case PageAddOverlay:
			a.addOverlay = NewAddOverlay(a.cfg)
		case PageStatusView:
			a.statusView = NewStatusView(a.cfg)
		}
		return a, nil
	}

	// delegate to current page
	var cmd tea.Cmd
	switch a.page {
	case PageLangSelect:
		var m tea.Model
		m, cmd = a.langSelect.Update(msg)
		a.langSelect = m.(LangSelectModel)
	case PageMainMenu:
		var m tea.Model
		m, cmd = a.mainMenu.Update(msg)
		a.mainMenu = m.(MainMenuModel)
	case PageGroupConfig:
		var m tea.Model
		m, cmd = a.groupCfg.Update(msg)
		a.groupCfg = m.(GroupConfigModel)
	case PageStatusView:
		var m tea.Model
		m, cmd = a.statusView.Update(msg)
		a.statusView = m.(StatusViewModel)
	case PageConfirm:
		var m tea.Model
		m, cmd = a.confirm.Update(msg)
		a.confirm = m.(ConfirmModel)
	case PageAddOverlay:
		var m tea.Model
		m, cmd = a.addOverlay.Update(msg)
		a.addOverlay = m.(AddOverlayModel)
	}

	return a, cmd
}

func (a App) View() string {
	if a.quitting {
		return ""
	}

	switch a.page {
	case PageLangSelect:
		return a.langSelect.View()
	case PageMainMenu:
		return a.mainMenu.View()
	case PageGroupConfig:
		return a.groupCfg.View()
	case PageStatusView:
		return a.statusView.View()
	case PageConfirm:
		return a.confirm.View()
	case PageAddOverlay:
		return a.addOverlay.View()
	}
	return ""
}
