package design_transition

# Phase 2→3 transition gate: validates design docs exist before implementation

deny contains msg if {
    not input.design_file_exists
    msg := "Design document must exist on branch before implementation"
}

deny contains msg if {
    not input.plan_file_exists
    msg := "Implementation plan must exist on branch before implementation"
}

deny contains msg if {
    not has_label("ai:design-review")
    msg := "Design must have been reviewed (ai:design-review label required)"
}

has_label(name) if {
    input.labels[_] == name
}
