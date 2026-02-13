#!/usr/bin/env bash
# .github/workflows/setup-workflows.sh
# Setup script for AI automation workflows
# Reads secrets from .env file and configures GitHub repository

set -euo pipefail

# Disable pager for gh commands (prevents script from hanging)
export GH_PAGER=""

# =============================================================================
# Configuration
# =============================================================================

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(git rev-parse --show-toplevel)"
ENV_FILE="${ENV_FILE:-.env}"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# =============================================================================
# Helper Functions
# =============================================================================

print_header() {
    echo -e "\n${BLUE}════════════════════════════════════════════════════════════${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}════════════════════════════════════════════════════════════${NC}"
}

print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}⚠${NC} $1"
}

print_info() {
    echo -e "${BLUE}ℹ${NC} $1"
}

# =============================================================================
# Prerequisites Check
# =============================================================================

check_prerequisites() {
    print_header "Checking Prerequisites"

    local has_errors=false

    # Check gh CLI
    if command -v gh &> /dev/null; then
        print_success "gh CLI: $(gh --version | head -1)"
    else
        print_error "gh CLI not found. Install from https://cli.github.com/"
        has_errors=true
    fi

    # Check gh auth status
    if gh auth status &> /dev/null; then
        print_success "gh auth: Authenticated"
    else
        print_error "gh auth: Not authenticated. Run 'gh auth login'"
        has_errors=true
    fi

    # Check if in a git repo
    if git rev-parse --git-dir &> /dev/null; then
        print_success "Git repo: $(git remote get-url origin 2>/dev/null || echo 'No remote')"
    else
        print_error "Not in a git repository"
        has_errors=true
    fi

    # Check .env file
    if [[ -f "$REPO_ROOT/$ENV_FILE" ]]; then
        print_success "Env file: $ENV_FILE found"
    else
        print_error "Env file: $ENV_FILE not found"
        print_info "Create $ENV_FILE with the following variables:"
        echo "    SLACK_BOT_TOKEN=xoxb-..."
        echo "    SLACK_CHANNEL_ID=C..."
        has_errors=true
    fi

    if $has_errors; then
        echo ""
        print_error "Prerequisites check failed. Please fix the issues above."
        exit 1
    fi

    print_success "All prerequisites met!"
}

# =============================================================================
# Load Environment Variables
# =============================================================================

load_env() {
    print_header "Loading Environment Variables"

    local env_path="$REPO_ROOT/$ENV_FILE"

    # Source the .env file safely (only export valid variable assignments)
    # Note: Using 'cat' piped to while ensures all lines are read, even without trailing newline
    while IFS= read -r line || [[ -n "$line" ]]; do
        # Skip comments and empty lines
        [[ -z "$line" || "$line" =~ ^[[:space:]]*# ]] && continue

        # Remove carriage return (Windows CRLF)
        line="${line%$'\r'}"

        # Extract key and value (split on first '=')
        key="${line%%=*}"
        value="${line#*=}"

        # Remove leading/trailing whitespace from key
        key=$(echo "$key" | xargs)

        # Skip if not a valid variable name
        [[ ! "$key" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] && continue

        # Remove surrounding quotes from value if present
        value="${value#\"}"
        value="${value%\"}"
        value="${value#\'}"
        value="${value%\'}"

        # Trim whitespace from value
        value="${value#"${value%%[![:space:]]*}"}"  # trim leading
        value="${value%"${value##*[![:space:]]}"}"  # trim trailing

        # Export the variable
        export "$key=$value"

        # Mask the value for display
        local masked_value
        if [[ ${#value} -gt 8 ]]; then
            masked_value="${value:0:4}...${value: -4}"
        else
            masked_value="****"
        fi
        print_info "Loaded: $key=$masked_value"

    done < "$env_path"

    # Verify required variables (ANTHROPIC_API_KEY not needed - Claude CLI uses its own auth)
    local required_vars=("SLACK_BOT_TOKEN" "SLACK_CHANNEL_ID")
    local missing_vars=()

    for var in "${required_vars[@]}"; do
        if [[ -z "${!var:-}" ]]; then
            missing_vars+=("$var")
        fi
    done

    if [[ ${#missing_vars[@]} -gt 0 ]]; then
        echo ""
        print_error "Missing required variables in $ENV_FILE:"
        for var in "${missing_vars[@]}"; do
            echo "    - $var"
        done
        exit 1
    fi

    print_success "All required variables loaded!"
}

# =============================================================================
# Setup GitHub Secrets
# =============================================================================

setup_secrets() {
    print_header "Setting Up GitHub Secrets"

    # Note: ANTHROPIC_API_KEY not needed - Claude CLI uses its own authentication
    local secrets=(
        "SLACK_BOT_TOKEN"
        "SLACK_CHANNEL_ID"
    )

    for secret_name in "${secrets[@]}"; do
        local secret_value="${!secret_name:-}"

        if [[ -z "$secret_value" ]]; then
            print_warning "Skipping $secret_name (not set)"
            continue
        fi

        echo -n "  Setting $secret_name... "

        if echo "$secret_value" | gh secret set "$secret_name" 2>/dev/null; then
            print_success "Done"
        else
            print_error "Failed"
        fi
    done

    echo ""
    print_info "Verifying secrets..."
    GH_PAGER="" gh secret list
}

# =============================================================================
# Setup GitHub Labels
# =============================================================================

setup_labels() {
    print_header "Setting Up GitHub Labels"

    # Label definitions: name|color|description
    # Multi-pipeline labels (ai-code-dev + ai-backlog-building + future pipelines)
    local labels=(
        # === Shared labels ===
        "ai:cancel|E53E3E|Cancel the AI pipeline"
        "ai:needs-human-review|E53E3E|Escalated for human review"

        # === ai-code-dev pipeline ===
        # Trigger
        "ai:automate|5319E7|Trigger AI code development pipeline"
        # Phase 1: Survey
        "ai:survey-review|9F7AEA|Survey ready for human review"
        "ai:survey-enhance|D69E2E|Request survey refinement"
        "ai:survey-approved|38A169|Approve survey, proceed to design"
        # Phase 2: Design
        "ai:designing|3182CE|Design generation in progress"
        "ai:design-review|805AD5|Design ready for human review"
        "ai:design-approved|38A169|Approve design, proceed to implementation"
        # Phase 3: Implementation
        "ai:implementing|3182CE|AI is implementing the solution"
        "ai:created|63B3ED|PR created by AI"
        # Phase 4: Fix
        "ai:fixing|ED8936|AI fixing PR review feedback"

        # === ai-backlog-building pipeline ===
        # Trigger
        "ai:backlog|5319E7|Start backlog building pipeline"
        # Phase 1: Survey
        "ai:backlog-survey-review|9F7AEA|Backlog survey ready for human input"
        "ai:backlog-survey-enhance|D69E2E|Request backlog survey refinement"
        "ai:backlog-survey-approved|38A169|Approve backlog survey, start analysis"
        # Phase 2: Build Stories
        "ai:backlog-building|3182CE|Building user stories in progress"
        "ai:backlog-stories-review|805AD5|User stories ready for review"
        "ai:backlog-stories-approved|38A169|Approve stories, create issues"
        # Phase 3: Create Issues
        "ai:backlog-creating|3182CE|Creating GitHub issues"
        "ai:backlog-complete|38A169|Backlog pipeline complete"

        # === ai-blackbox-testing pipeline ===
        # Trigger
        "ai:blackbox|5319E7|Start blackbox exploratory testing pipeline"
        # Phase 1: Survey
        "ai:blackbox-survey-review|9F7AEA|Blackbox survey ready for human input"
        "ai:blackbox-survey-enhance|D69E2E|Request blackbox survey refinement"
        "ai:blackbox-survey-approved|38A169|Approve blackbox survey, start exploration"
        # Phase 2: Explore & Test
        "ai:blackbox-exploring|3182CE|Exploratory testing in progress"
        "ai:blackbox-findings-review|805AD5|Findings ready for review"
        "ai:blackbox-findings-approved|38A169|Approve findings, create issues"
        # Phase 3: Create Issues
        "ai:blackbox-creating|3182CE|Creating GitHub issues from findings"
        "ai:blackbox-complete|38A169|Blackbox testing pipeline complete"
        # Rerun
        "ai:blackbox-rerun|D69E2E|Rerun exploratory testing after fixes"
    )

    for label_def in "${labels[@]}"; do
        IFS='|' read -r name color description <<< "$label_def"

        echo -n "  Creating label '$name'... "

        # Try to create, if exists try to update
        if gh label create "$name" --color "$color" --description "$description" 2>/dev/null; then
            print_success "Created"
        elif gh label edit "$name" --color "$color" --description "$description" 2>/dev/null; then
            print_success "Updated"
        else
            print_warning "Skipped (may already exist)"
        fi
    done

    echo ""
    print_info "Current labels:"
    gh label list --limit 20 | grep -E "^ai:|^needs-" || true
}

# =============================================================================
# Setup Branch Protection (Optional)
# =============================================================================

setup_branch_protection() {
    print_header "Setting Up Branch Protection (Optional)"

    print_info "This will set up branch protection for 'main' and 'develop'"
    read -p "Do you want to set up branch protection? [y/N] " -n 1 -r
    echo ""

    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "Skipping branch protection setup"
        return
    fi

    # Main branch protection
    echo -n "  Protecting 'main' branch... "
    if gh api repos/{owner}/{repo}/branches/main/protection \
        --method PUT \
        --field required_status_checks='{"strict":true,"contexts":["CI"]}' \
        --field enforce_admins=false \
        --field required_pull_request_reviews='{"required_approving_review_count":1}' \
        --field restrictions=null \
        --silent 2>/dev/null; then
        print_success "Done"
    else
        print_warning "Failed (may require admin permissions)"
    fi

    # Develop branch protection (less strict)
    echo -n "  Protecting 'develop' branch... "
    if gh api repos/{owner}/{repo}/branches/develop/protection \
        --method PUT \
        --field required_status_checks='{"strict":false,"contexts":[]}' \
        --field enforce_admins=false \
        --field required_pull_request_reviews=null \
        --field restrictions=null \
        --silent 2>/dev/null; then
        print_success "Done"
    else
        print_warning "Failed (may require admin permissions)"
    fi
}

# =============================================================================
# Verify Setup
# =============================================================================

verify_setup() {
    print_header "Verifying Setup"

    local has_warnings=false

    # Check secrets (ANTHROPIC_API_KEY not needed - Claude CLI uses its own auth)
    echo "Checking secrets..."
    local secret_list
    secret_list=$(gh secret list 2>/dev/null || echo "")

    for secret in SLACK_BOT_TOKEN SLACK_CHANNEL_ID; do
        if echo "$secret_list" | grep -q "^$secret"; then
            print_success "Secret '$secret' is set"
        else
            print_warning "Secret '$secret' is NOT set"
            has_warnings=true
        fi
    done

    # Check labels
    echo ""
    echo "Checking labels..."
    local label_list
    label_list=$(gh label list --limit 50 2>/dev/null || echo "")

    for label in ai:cancel ai:needs-human-review ai:automate ai:survey-review ai:survey-enhance ai:survey-approved ai:designing ai:design-review ai:design-approved ai:implementing ai:created ai:fixing ai:backlog ai:backlog-survey-review ai:backlog-survey-enhance ai:backlog-survey-approved ai:backlog-building ai:backlog-stories-review ai:backlog-stories-approved ai:backlog-creating ai:backlog-complete ai:blackbox ai:blackbox-survey-review ai:blackbox-survey-enhance ai:blackbox-survey-approved ai:blackbox-exploring ai:blackbox-findings-review ai:blackbox-findings-approved ai:blackbox-creating ai:blackbox-complete ai:blackbox-rerun; do
        if echo "$label_list" | grep -q "^$label"; then
            print_success "Label '$label' exists"
        else
            print_warning "Label '$label' is MISSING"
            has_warnings=true
        fi
    done

    # Check workflows exist
    echo ""
    echo "Checking workflow files..."
    local workflows=(
        "ai-dispatcher.yml"
        # ai-code-dev
        "ai-code-dev/ai-survey.yml"
        "ai-code-dev/ai-survey-enhance.yml"
        "ai-code-dev/ai-design.yml"
        "ai-code-dev/ai-design-enhance.yml"
        "ai-code-dev/ai-implement.yml"
        "ai-code-dev/ai-fix.yml"
        # ai-backlog-building
        "ai-backlog-building/ai-backlog-survey.yml"
        "ai-backlog-building/ai-backlog-survey-enhance.yml"
        "ai-backlog-building/ai-backlog-build.yml"
        "ai-backlog-building/ai-backlog-enhance.yml"
        "ai-backlog-building/ai-backlog-create.yml"
        # ai-blackbox-testing
        "ai-blackbox-testing/ai-blackbox-survey.yml"
        "ai-blackbox-testing/ai-blackbox-survey-enhance.yml"
        "ai-blackbox-testing/ai-blackbox-explore.yml"
        "ai-blackbox-testing/ai-blackbox-enhance.yml"
        "ai-blackbox-testing/ai-blackbox-create.yml"
        "ai-blackbox-testing/ai-blackbox-rerun.yml"
    )

    local workflows_dir="$REPO_ROOT/.github/workflows"
    for workflow in "${workflows[@]}"; do
        if [[ -f "$workflows_dir/$workflow" ]]; then
            print_success "Workflow '$workflow' exists"
        else
            print_warning "Workflow '$workflow' is MISSING"
            has_warnings=true
        fi
    done

    echo ""
    if $has_warnings; then
        print_warning "Setup completed with warnings. Please review above."
    else
        print_success "All checks passed! Setup complete."
    fi
}

# =============================================================================
# Print Usage Instructions
# =============================================================================

print_usage() {
    print_header "Usage Instructions"

    echo "Available AI pipelines:"
    echo ""
    echo "  [ai-code-dev] Add 'ai:automate' label to start"
    echo "     Phase 1 - Survey: AI generates requirements survey in issue body"
    echo "       - Edit the body to answer questions"
    echo "       - Add 'ai:survey-enhance' for refinement or 'ai:survey-approved' to proceed"
    echo "     Phase 2 - Design: AI creates design doc + implementation plan on branch"
    echo "       - Post comments with feedback"
    echo "       - Add 'ai:design-approved' to proceed"
    echo "     Phase 3 - Implement: AI implements with self-review loop, creates PR"
    echo "     Phase 4 - Fix: On 'changes_requested' review, AI pushes fixes"
    echo ""
    echo "  [ai-backlog-building] Add 'ai:backlog' label to start"
    echo "     Phase 1 - Survey: AI generates backlog scoping survey"
    echo "       - Edit the body to answer questions"
    echo "       - Add 'ai:backlog-survey-enhance' or 'ai:backlog-survey-approved'"
    echo "     Phase 2 - Build Stories: AI analyzes codebase, generates user stories"
    echo "       - Post comments with feedback"
    echo "       - Add 'ai:backlog-stories-approved' to create issues"
    echo "     Phase 3 - Create Issues: Shell script creates GitHub issues from stories"
    echo ""
    echo "  [ai-blackbox-testing] Add 'ai:blackbox' label to start"
    echo "     Phase 1 - Survey: AI generates exploratory testing survey"
    echo "       - Edit the body to answer questions (environment, test data, scope)"
    echo "       - Add 'ai:blackbox-survey-enhance' or 'ai:blackbox-survey-approved'"
    echo "     Phase 2 - Explore & Test: AI performs blackbox exploratory testing"
    echo "       - Post comments with feedback on findings"
    echo "       - Add 'ai:blackbox-findings-approved' to create issues"
    echo "     Phase 3 - Create Issues: Shell script creates GitHub issues from findings"
    echo "     Rerun: Add 'ai:blackbox-rerun' after fixes for another round"
    echo ""
    echo "  Cancel anytime: Add 'ai:cancel' label"
    echo ""
    echo "  Monitor progress via Slack notifications (threaded per issue)"
    echo ""
    print_info "See .github/workflows/README.md for detailed documentation"
}

# =============================================================================
# Main
# =============================================================================

main() {
    echo -e "${BLUE}"
    echo "╔═══════════════════════════════════════════════════════════╗"
    echo "║         AI Workflow Setup Script                          ║"
    echo "╚═══════════════════════════════════════════════════════════╝"
    echo -e "${NC}"

    # Parse arguments
    case "${1:-all}" in
        secrets)
            check_prerequisites
            load_env
            setup_secrets
            ;;
        labels)
            check_prerequisites
            setup_labels
            ;;
        verify)
            check_prerequisites
            verify_setup
            ;;
        help|--help|-h)
            echo "Usage: $0 [command]"
            echo ""
            echo "Commands:"
            echo "  all       Run full setup (default)"
            echo "  secrets   Set up GitHub secrets only"
            echo "  labels    Set up GitHub labels only"
            echo "  verify    Verify current setup"
            echo "  help      Show this help message"
            echo ""
            echo "Environment variables:"
            echo "  ENV_FILE  Path to .env file (default: .env)"
            ;;
        all|*)
            check_prerequisites
            load_env
            setup_secrets
            setup_labels
            setup_branch_protection
            verify_setup
            print_usage
            ;;
    esac
}

main "$@"
