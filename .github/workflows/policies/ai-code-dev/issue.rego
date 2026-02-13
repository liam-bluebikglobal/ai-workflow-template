package issue

import data.paths

# Deny if issue has no title
deny contains msg if {
    input.issue.title == ""
    msg := "Issue must have a title"
}

# Deny if issue has no body
deny contains msg if {
    input.issue.body == ""
    msg := "Issue must have a body/description"
}

# Deny if issue body is too short (less than 20 chars)
deny contains msg if {
    count(input.issue.body) < 20
    msg := "Issue body must be at least 20 characters"
}

# Warn if a PR already exists for this issue
warn contains msg if {
    input.existing_pr_count > 0
    msg := sprintf("A PR already exists for this issue (count: %d)", [input.existing_pr_count])
}
