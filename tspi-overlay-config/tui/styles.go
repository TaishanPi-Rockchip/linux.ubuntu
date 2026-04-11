package tui

import (
	"fmt"
	"strings"

	"github.com/charmbracelet/lipgloss"
)

const pageWidth = 50

// color palette
var (
	colorPrimary = lipgloss.Color("62")  // purple
	colorAccent  = lipgloss.Color("86")  // green
	colorDanger  = lipgloss.Color("196") // red
	colorWarning = lipgloss.Color("214") // orange
	colorMuted   = lipgloss.Color("241") // gray
	colorText    = lipgloss.Color("252") // light gray
	colorWhite   = lipgloss.Color("15")  // white
	colorDarkBg  = lipgloss.Color("236") // dark gray
	colorSelBg   = lipgloss.Color("237") // selection background
)

// header box: rounded border, primary color
var HeaderBox = lipgloss.NewStyle().
	Border(lipgloss.RoundedBorder()).
	BorderForeground(colorPrimary).
	Foreground(colorWhite).
	Bold(true).
	Padding(0, 2).
	Width(pageWidth)

// footer box: rounded border, muted
var FooterBox = lipgloss.NewStyle().
	Border(lipgloss.RoundedBorder()).
	BorderForeground(colorMuted).
	Foreground(colorMuted).
	Padding(0, 1).
	Width(pageWidth)

// content area styles
var (
	ItemStyle = lipgloss.NewStyle().
			Foreground(colorText)

	SelectedItemStyle = lipgloss.NewStyle().
				Foreground(colorAccent).
				Bold(true)

	DescStyle = lipgloss.NewStyle().
			Foreground(colorMuted)

	ActiveStyle = lipgloss.NewStyle().
			Foreground(colorAccent).
			Bold(true)

	InactiveStyle = lipgloss.NewStyle().
			Foreground(colorMuted)

	EnableStyle = lipgloss.NewStyle().
			Foreground(colorAccent).
			Bold(true)

	DisableStyle = lipgloss.NewStyle().
			Foreground(colorDanger)

	WarningStyle = lipgloss.NewStyle().
			Foreground(colorWarning).
			Bold(true)

	RadioOnStyle = lipgloss.NewStyle().
			Foreground(colorAccent).
			Bold(true)

	RadioOffStyle = lipgloss.NewStyle().
			Foreground(colorMuted)

	BadgeEnabled = lipgloss.NewStyle().
			Foreground(colorAccent).
			Bold(true)

	BadgeDisabled = lipgloss.NewStyle().
			Foreground(colorMuted)
)

// renderPage builds the standard 3-section layout:
//
//	╭─ title ──────────────────────────────╮
//	│  title text                          │
//	╰──────────────────────────────────────╯
//
//	  content
//
//	╭─ keys ───────────────────────────────╮
//	│  hint text                           │
//	╰──────────────────────────────────────╯
func renderPage(title, content, hints string) string {
	var b strings.Builder
	b.WriteString(HeaderBox.Render(title))
	b.WriteString("\n\n")
	b.WriteString(content)
	b.WriteString("\n\n")
	b.WriteString(FooterBox.Render(hints))
	b.WriteString("\n")
	return b.String()
}

// renderListItem renders a single list item with cursor indicator
// focused: whether cursor is on this item
// marker: prefix like "●", "○", "▸", or ""
// label: main text
// desc: optional second line (empty string to skip)
func renderListItem(focused bool, marker, label, desc string) string {
	cursor := "  "
	style := ItemStyle
	if focused {
		cursor = "▸ "
		style = SelectedItemStyle
	}

	line := fmt.Sprintf("%s%s %s", cursor, marker, style.Render(label))

	if desc != "" {
		line += "\n" + fmt.Sprintf("    %s", DescStyle.Render(desc))
	}
	return line
}

// renderRadioItem renders a radio list item with ●/○ marker
func renderRadioItem(focused, selected bool, label, desc string) string {
	marker := RadioOffStyle.Render("○")
	if selected {
		marker = RadioOnStyle.Render("●")
	}
	return renderListItem(focused, marker, label, desc)
}

// padLines indents every line of s by prefix
func padLines(s, prefix string) string {
	lines := strings.Split(s, "\n")
	for i, l := range lines {
		lines[i] = prefix + l
	}
	return strings.Join(lines, "\n")
}
