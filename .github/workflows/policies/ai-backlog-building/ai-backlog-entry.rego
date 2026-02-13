package backlog

# Backlog pipeline entry gate: validates issue is suitable for backlog survey

deny contains msg if {
    input.issue.title == ""
    msg := "Issue must have a title"
}

deny contains msg if {
    input.issue.body == ""
    msg := "Issue must have a body"
}

deny contains msg if {
    count(input.issue.title) < 5
    msg := "Issue title must be at least 5 characters"
}

deny contains msg if {
    count(input.issue.body) < 20
    msg := "Issue body must be at least 20 characters"
}

deny contains msg if {
    label := input.labels[_]
    label == "ai:backlog-building"
    msg := "Cannot start backlog survey: story building already in progress"
}

deny contains msg if {
    label := input.labels[_]
    label == "ai:backlog-creating"
    msg := "Cannot start backlog survey: issue creation already in progress"
}

warn contains msg if {
    not contains(input.issue.body, "backlog")
    not contains(input.issue.body, "stories")
    not contains(input.issue.body, "analyze")
    not contains(input.issue.body, "audit")
    not contains(input.issue.body, "tech debt")
    not contains(input.issue.body, "coverage")
    not contains(input.issue.body, "missing")
    not contains(input.issue.body, "gap")
    msg := "Issue body may not describe a backlog analysis task"
}
