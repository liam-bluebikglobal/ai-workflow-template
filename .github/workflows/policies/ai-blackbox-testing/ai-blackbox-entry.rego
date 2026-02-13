package blackbox

# Blackbox testing pipeline entry gate: validates issue is suitable for exploratory testing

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
    label == "ai:blackbox-exploring"
    msg := "Cannot start blackbox survey: exploration already in progress"
}

deny contains msg if {
    label := input.labels[_]
    label == "ai:blackbox-creating"
    msg := "Cannot start blackbox survey: issue creation already in progress"
}

warn contains msg if {
    not contains(input.issue.body, "test")
    not contains(input.issue.body, "blackbox")
    not contains(input.issue.body, "exploratory")
    not contains(input.issue.body, "QA")
    not contains(input.issue.body, "bug")
    not contains(input.issue.body, "endpoint")
    not contains(input.issue.body, "API")
    not contains(input.issue.body, "UI")
    msg := "Issue body may not describe a blackbox testing task"
}
