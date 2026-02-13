package pr_merge

import data.paths

# Deny if PR is not approved by AI
deny contains msg if {
    not has_label("ai:approved")
    msg := "PR must be approved by AI review before merging"
}

# Deny if CI has not passed
deny contains msg if {
    input.ci_status != "success"
    msg := sprintf("CI must pass before merging (current status: %s)", [input.ci_status])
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
