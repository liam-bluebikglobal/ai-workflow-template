package survey

# Phase 1 entry gate: validates issue is suitable for survey generation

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
    label == "ai:implementing"
    msg := "Cannot start survey: implementation already in progress"
}

deny contains msg if {
    label := input.labels[_]
    label == "ai:designing"
    msg := "Cannot start survey: design phase already in progress"
}

warn contains msg if {
    not contains(input.issue.body, "should")
    not contains(input.issue.body, "want")
    not contains(input.issue.body, "need")
    not contains(input.issue.body, "add")
    not contains(input.issue.body, "create")
    not contains(input.issue.body, "fix")
    not contains(input.issue.body, "update")
    msg := "Issue body may lack a clear action verb"
}
