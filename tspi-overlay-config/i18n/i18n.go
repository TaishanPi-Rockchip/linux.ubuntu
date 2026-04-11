package i18n

import (
	"os"
	"strings"
)

// Lang represents a language code
type Lang string

const (
	LangZh Lang = "zh"
	LangEn Lang = "en"
)

var currentLang Lang = LangZh

// SetLang sets the current language
func SetLang(lang Lang) {
	currentLang = lang
}

// GetLang returns the current language
func GetLang() Lang {
	return currentLang
}

// DetectLang detects language from environment variables
func DetectLang() Lang {
	for _, env := range []string{"LANG", "LC_ALL", "LC_MESSAGES", "LANGUAGE"} {
		val := os.Getenv(env)
		if val == "" {
			continue
		}
		val = strings.ToLower(val)
		if strings.HasPrefix(val, "zh") {
			return LangZh
		}
		if strings.HasPrefix(val, "en") {
			return LangEn
		}
	}
	return LangZh // default to Chinese
}

// bilingual string tables
var strings_zh = map[string]string{
	"app.title":           "TaishanPi-3 设备树插件配置",
	"menu.configure":      "配置",
	"menu.view_config":    "查看当前配置",
	"menu.add_new":        "添加新插件",
	"menu.disable_all":    "全部禁用",
	"menu.exit":           "退出",
	"hint.navigate":       "↑↓ 移动  回车 选择  q 退出",
	"hint.select":         "↑↓ 移动  空格 选择  回车 确认  Esc 返回",
	"hint.confirm":        "Y 确认  N 取消",
	"group.disable":       "禁用",
	"group.disable_desc":  "不使用",
	"status.active":       "已启用的设备树插件：",
	"status.none":         "当前没有启用任何设备树插件",
	"status.config_file":  "配置文件",
	"confirm.title":       "确认变更",
	"confirm.apply":       "即将应用以下变更：",
	"confirm.enable":      "启用",
	"confirm.disable":     "禁用",
	"confirm.write":       "变更将写入 /boot/overlays/overlays.ini，重启后生效。",
	"confirm.continue":    "是否继续？",
	"saved.title":         "配置已保存",
	"saved.msg":           "配置已成功写入 /boot/overlays/overlays.ini",
	"reboot.ask":          "是否立即重启使配置生效？",
	"reboot.warn":         "请确保没有未保存的工作",
	"reboot.now":          "立即重启",
	"reboot.later":        "稍后手动重启",
	"error.need_root":     "此工具需要 root 权限，请使用 sudo 运行",
	"error.mutex":         "互斥冲突：同组 [%s] 内不能同时启用多个插件",
	"error.not_found":     "未找到 overlay: %s",
	"error.already_on":    "%s 已经是启用状态",
	"error.already_off":   "%s 已经是禁用状态",
	"add.no_unregistered": "没有检测到未注册的插件文件。\n请先将 .dtbo 文件上传到 /boot/overlays/ 目录。",
	"add.select_file":     "选择未注册的 dtbo 文件",
	"add.name_zh":         "中文名称",
	"add.name_en":         "英文名称",
	"add.desc_zh":         "中文描述",
	"add.desc_en":         "英文描述",
	"add.select_group":    "选择互斥分组",
	"add.no_mutex":        "无互斥（可与其他插件同时启用）",
	"add.new_group":       "新建分组...",
	"add.done":            "插件注册成功！",
	"add.enable_now":      "是否立即启用该插件？",
	"cli.list_desc":       "列出所有已注册的 overlay",
	"cli.enable_desc":     "启用指定的 overlay",
	"cli.disable_desc":    "禁用指定的 overlay",
	"cli.status_desc":     "查看当前已启用的 overlay",
	"cli.disableall_desc": "禁用所有 overlay",
	"no_changes":          "配置没有发生变化。",
	"disabled_all":        "已禁用所有设备树插件",
	"disable_all_confirm": "确认禁用所有设备树插件？\n这将清除 overlays.ini 中所有已启用的插件。",
}

var strings_en = map[string]string{
	"app.title":           "TaishanPi-3 Device Tree Overlay Config",
	"menu.configure":      "Configure",
	"menu.view_config":    "View Current Config",
	"menu.add_new":        "Add New Overlay",
	"menu.disable_all":    "Disable All",
	"menu.exit":           "Exit",
	"hint.navigate":       "↑↓ Move  Enter Select  q Quit",
	"hint.select":         "↑↓ Move  Space Select  Enter Confirm  Esc Back",
	"hint.confirm":        "Y Confirm  N Cancel",
	"group.disable":       "Disable",
	"group.disable_desc":  "Do not use",
	"status.active":       "Active overlays:",
	"status.none":         "No overlays are currently active",
	"status.config_file":  "Config file",
	"confirm.title":       "Confirm Changes",
	"confirm.apply":       "The following changes will be applied:",
	"confirm.enable":      "Enable",
	"confirm.disable":     "Disable",
	"confirm.write":       "Changes will be written to /boot/overlays/overlays.ini. A reboot is required.",
	"confirm.continue":    "Continue?",
	"saved.title":         "Config Saved",
	"saved.msg":           "Config written to /boot/overlays/overlays.ini",
	"reboot.ask":          "Reboot now to apply changes?",
	"reboot.warn":         "Make sure all your work is saved",
	"reboot.now":          "Reboot Now",
	"reboot.later":        "Reboot Later",
	"error.need_root":     "Root privileges required. Please run with sudo",
	"error.mutex":         "Mutex conflict: cannot enable multiple overlays in group [%s]",
	"error.not_found":     "Overlay not found: %s",
	"error.already_on":    "%s is already enabled",
	"error.already_off":   "%s is already disabled",
	"add.no_unregistered": "No unregistered overlay files detected.\nPlease upload .dtbo files to /boot/overlays/ first.",
	"add.select_file":     "Select unregistered dtbo file",
	"add.name_zh":         "Chinese Name",
	"add.name_en":         "English Name",
	"add.desc_zh":         "Chinese Description",
	"add.desc_en":         "English Description",
	"add.select_group":    "Select Mutex Group",
	"add.no_mutex":        "No mutex (can coexist with others)",
	"add.new_group":       "Create new group...",
	"add.done":            "Overlay registered successfully!",
	"add.enable_now":      "Enable this overlay now?",
	"cli.list_desc":       "List all registered overlays",
	"cli.enable_desc":     "Enable the specified overlay",
	"cli.disable_desc":    "Disable the specified overlay",
	"cli.status_desc":     "Show currently active overlays",
	"cli.disableall_desc": "Disable all overlays",
	"no_changes":          "Configuration unchanged.",
	"disabled_all":        "All overlays have been disabled",
	"disable_all_confirm": "Disable all device tree overlays?\nThis will disable all enabled overlays in overlays.ini.",
}

// T returns the localized string for the given key
func T(key string) string {
	if currentLang == LangEn {
		if s, ok := strings_en[key]; ok {
			return s
		}
	}
	if s, ok := strings_zh[key]; ok {
		return s
	}
	return key
}
