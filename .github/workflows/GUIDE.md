# AI Workflow Setup Guide

## Prerequisites

Install these tools on your self-hosted runner:

| Tool | Install | Verify |
|------|---------|--------|
| Claude CLI | `npm i -g @anthropic-ai/claude-code` | `claude --version` |
| conftest | `brew install conftest` | `conftest --version` |
| jq | `brew install jq` | `jq --version` |
| gh CLI | `brew install gh` | `gh --version` |
| Node.js 20 | `nvm install 20` | `node --version` |

## Step 1: Create .env

Create `.env` in project root:

```
SLACK_BOT_TOKEN=xoxb-your-token
SLACK_CHANNEL_ID=C0123456789
```

**Get Slack Bot Token:** [Create Slack App](https://api.slack.com/apps) → OAuth & Permissions → Bot Token

**Get Channel ID:** Right-click channel → View channel details → Copy ID

## Step 2: Run Setup Script

```bash
bash .github/workflows/scripts/setup-workflows.sh
```

This configures: GitHub secrets, labels, branch protection (optional)

## Step 3: Set Up Self-Hosted Runner

1. Go to: Settings → Actions → Runners → New self-hosted runner
2. Follow GitHub's install instructions
3. Install required tools (see Prerequisites)
4. Start runner: `./run.sh`

## Step 4: Verify

```bash
bash .github/workflows/scripts/setup-workflows.sh verify
```

## Step 5: Test

1. Create an issue
2. Add `ai:automate` label
3. Watch the pipeline run!

## Troubleshooting

### Workflow not triggering
- Check runner is online: Settings → Actions → Runners
- Verify labels are created: Issues → Labels
- Check secrets are set: Settings → Secrets

### Claude CLI errors
- Verify authentication: `claude --version`
- Check Claude Code is logged in

### OPA policy failures
- Verify conftest installed: `conftest --version`
- Check policy files exist in `.github/workflows/policies/`
