# ai-analysis-entry.rego
# Pipeline: ai-code-analysis
# Gate: Validates issue before starting code analysis scan
#
# Checks:
#   - Issue has non-empty title (min 1 char)
#   - Issue has non-empty body (min 20 chars) describing analysis scope
#   - Issue does not already have analysis:scanning label (prevent re-entry)
#
# TODO: Implement policy rules

package analysis
