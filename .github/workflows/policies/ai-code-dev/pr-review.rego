package pr_review

import data.paths

# Warn if PR doesn't have ai:created label
warn contains msg if {
    not has_label("ai:created")
    msg := "PR was not created by AI automation"
}

# Deny if any changed file is outside allowed paths
deny contains msg if {
    file := input.changed_files[_]
    not paths.file_allowed(file)
    msg := sprintf("Modified file outside allowed paths: %s", [file])
}

# Helper to check if a label exists
has_label(name) if {
    input.labels[_] == name
}
