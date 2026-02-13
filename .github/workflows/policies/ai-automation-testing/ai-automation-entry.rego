# ai-automation-entry.rego
# Pipeline: ai-automation-testing
# Gate: Validates issue before starting test generation
#
# Checks:
#   - Issue has non-empty title (min 1 char)
#   - Issue has non-empty body (min 20 chars) describing coverage scope
#   - Issue does not already have autotest:analyzing label (prevent re-entry)
#
# TODO: Implement policy rules

package automation
