package engine

// CheckMutex checks whether the selected overlay list has mutex conflicts
func CheckMutex(cfg *Config, selected []string) []MutexConflict {
	// classify by group
	groupActive := make(map[string][]string)
	for _, filename := range selected {
		ov, ok := cfg.ByFile[filename]
		if !ok || ov.Group == "" {
			continue
		}
		groupActive[ov.Group] = append(groupActive[ov.Group], filename)
	}

	var conflicts []MutexConflict
	for gid, files := range groupActive {
		if len(files) <= 1 {
			continue
		}
		// find group name
		name := gid
		for _, g := range cfg.Groups {
			if g.ID == gid {
				name = g.NameZh
				break
			}
		}
		conflicts = append(conflicts, MutexConflict{
			GroupID:   gid,
			GroupName: name,
			Files:     files,
		})
	}
	return conflicts
}
