# AI Workflow Template

GitHub Actions template for AI-powered automation pipelines using Claude Code. Add label-driven, human-in-the-loop AI workflows to any repository.

## Pipelines

| Pipeline | Trigger Label | Purpose |
|----------|---------------|---------|
| **ai-code-dev** | `ai:automate` | Issue-to-PR: Survey -> Design -> Implement -> Fix |
| **ai-backlog-building** | `ai:backlog` | Analyze codebase and generate user stories as GitHub issues |
| **ai-blackbox-testing** | `ai:blackbox` | Exploratory testing with findings as GitHub issues |
| **ai-code-analysis** | _(manual)_ | Static analysis scan and deep-dive reports |
| **ai-automation-testing** | _(manual)_ | Generate, run, and report on automated tests |

All pipelines are routed through a central **dispatcher** (`ai-dispatcher.yml`) and gated by human review at each phase.

## Architecture

```
HUMAN: Creates issue, adds trigger label
       |
       v
 +-- ai-dispatcher.yml --+
 |   Routes events to    |
 |   the correct pipeline |
 +------------------------+
       |
       v
 Phase 1: Survey (AI generates requirements, human reviews)
       |
       v
 Phase 2: Design/Build (AI creates plan, human reviews)
       |
       v
 Phase 3: Implement/Create (AI executes, creates PR/issues)
       |
       v
 Phase 4: Fix (AI addresses review feedback)
```

## Quick Start

### 1. Use This Template

Click **"Use this template"** on GitHub, or:

```bash
gh repo create my-project --template liam-bluebikglobal/ai-workflow-template --clone
cd my-project
```

### 2. Create .env

```bash
cp .env.example .env
# Edit .env with your values:
#   SLACK_BOT_TOKEN=xoxb-your-token
#   SLACK_CHANNEL_ID=C0123456789
```

**Get Slack Bot Token:** [Create Slack App](https://api.slack.com/apps) -> OAuth & Permissions -> Bot Token

**Get Channel ID:** Right-click channel -> View channel details -> Copy ID

### 3. Run Setup Script

```bash
bash .github/workflows/scripts/setup-workflows.sh
```

This configures GitHub secrets, labels, and optionally branch protection.

### 4. Set Up Self-Hosted Runner

The workflows require a self-hosted runner with these tools:

| Tool | Install | Verify |
|------|---------|--------|
| Claude CLI | `npm i -g @anthropic-ai/claude-code` | `claude --version` |
| conftest | `brew install conftest` | `conftest --version` |
| jq | `brew install jq` | `jq --version` |
| gh CLI | `brew install gh` | `gh --version` |
| Node.js 20 | `nvm install 20` | `node --version` |

### 5. Verify

```bash
bash .github/workflows/scripts/setup-workflows.sh verify
```

### 6. Test

1. Create an issue in your repository
2. Add the `ai:automate` label
3. Watch the pipeline run

## File Structure

```
.github/
  workflows/
    ai-dispatcher.yml                    # Central event router
    ai-code-dev/                         # Issue-to-PR pipeline (6 workflows)
    ai-backlog-building/                 # Backlog generation pipeline (5 workflows)
    ai-blackbox-testing/                 # Exploratory testing pipeline (6 workflows)
    ai-automation-testing/               # Automated testing pipeline (3 workflows)
    ai-code-analysis/                    # Code analysis pipeline (2 workflows)
    scripts/
      setup-workflows.sh                 # Setup secrets, labels, branch protection
    policies/
      ai-code-dev/                       # OPA policies for code-dev pipeline
      ai-backlog-building/               # OPA policies for backlog pipeline
      ai-blackbox-testing/               # OPA policies for blackbox pipeline
      ai-automation-testing/             # OPA policies for automation testing
      ai-code-analysis/                  # OPA policies for code analysis
      shared/                            # Shared policies (path whitelist)
    GUIDE.md                             # Detailed setup guide
.env.example                             # Example environment variables
```

## Label Schema

### Trigger Labels (Human-Applied)

| Label | Pipeline | Action |
|-------|----------|--------|
| `ai:automate` | code-dev | Start issue-to-PR pipeline |
| `ai:backlog` | backlog | Start backlog building pipeline |
| `ai:blackbox` | blackbox | Start exploratory testing pipeline |
| `ai:cancel` | any | Cancel pipeline at any phase |

### Phase Progression Labels

| Label | Meaning |
|-------|---------|
| `ai:survey-enhance` | Request survey refinement |
| `ai:survey-approved` | Approve survey, proceed to design |
| `ai:design-approved` | Approve design, proceed to implementation |
| `ai:backlog-survey-approved` | Approve backlog survey |
| `ai:backlog-stories-approved` | Approve stories, create issues |
| `ai:blackbox-survey-approved` | Approve blackbox survey |
| `ai:blackbox-findings-approved` | Approve findings, create issues |
| `ai:blackbox-rerun` | Rerun exploratory testing after fixes |

## OPA Policies

Policies enforce safety constraints:

| Policy | Purpose |
|--------|---------|
| `paths.rego` | Whitelist allowed file paths for AI modifications |
| `issue.rego` | Validate issue has title and body |
| `survey.rego` | Phase 1 entry gate |
| `design-transition.rego` | Phase 2->3 gate (design docs exist) |
| `pr-review.rego` | Validate PR has `ai:created`, files in whitelist |
| `pr-merge.rego` | Validate `ai:approved`, CI passed |

## Security

- No user content interpolation in `run:` blocks
- Issue/PR content fetched via `gh` CLI to temp files
- Only numeric IDs and GitHub-controlled URLs in `env:` blocks
- OPA policies enforce file path restrictions

## Required Secrets

| Secret | Purpose |
|--------|---------|
| `GITHUB_TOKEN` | GitHub API access (auto-provided) |
| `SLACK_BOT_TOKEN` | Slack notifications |
| `SLACK_CHANNEL_ID` | Target Slack channel |

## Customization

### Path Whitelist

Edit `.github/workflows/policies/shared/paths.rego` to control which files AI can modify.

### Retry Limits

Add `retries:N` label to issues (e.g., `retries:5`) to control self-review cycles. Default is 3.

### Merge Strategy

Add `merge:squash` or `merge:rebase` label to control PR merge behavior.

## License

MIT
