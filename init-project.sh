#!/usr/bin/env bash
# Initialize a new project with Atomic Spec (Atomic Traceability Model)
#
# Usage:
#   ./init-project.sh /path/to/new/project
#   ./init-project.sh /path/to/new/project --ai claude

set -e

# Get script directory (where Atomic Spec lives)
SOURCE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

# Parse arguments
TARGET_PATH=""
AI_AGENT="claude"

while [[ $# -gt 0 ]]; do
    case $1 in
        --ai)
            AI_AGENT="$2"
            shift 2
            ;;
        -h|--help)
            echo "Usage: $0 <target-path> [--ai <agent>]"
            echo ""
            echo "Arguments:"
            echo "  target-path    Path to initialize the new project"
            echo "  --ai <agent>   AI agent to use (claude, gemini, copilot, cursor, cursor-agent, windsurf)"
            echo "                 Note: 'cursor' and 'cursor-agent' are equivalent — the latter"
            echo "                 matches the Cursor CLI executable name used by the PyPI atomicspec CLI."
            echo ""
            echo "Example:"
            echo "  $0 ~/projects/my-app --ai claude"
            exit 0
            ;;
        *)
            TARGET_PATH="$1"
            shift
            ;;
    esac
done

if [[ -z "$TARGET_PATH" ]]; then
    echo "ERROR: Target path is required"
    echo "Usage: $0 <target-path> [--ai <agent>]"
    exit 1
fi

# v0.3+: allowlist-validate $AI_AGENT before passing it to sed (the placeholder
# substitution). Without this, an unsupported or malformed value (regex
# metacharacters, paths) would silently produce broken command templates.
case "$AI_AGENT" in
    claude|gemini|copilot|cursor|cursor-agent|windsurf) ;;
    *)
        echo "ERROR: --ai must be one of: claude, gemini, copilot, cursor, cursor-agent, windsurf"
        echo "       (got: '$AI_AGENT')"
        echo "       For other agents in the 17-agent matrix (qwen, opencode, codex, etc.),"
        echo "       use the PyPI atomicspec CLI: 'atomicspec init <path> --ai <agent>'."
        exit 2
        ;;
esac

echo "🚀 Initializing Atomic Spec (Atomic Traceability Model)"
echo "   Source: $SOURCE_DIR"
echo "   Target: $TARGET_PATH"
echo ""

# Create target directory if it doesn't exist
if [[ ! -d "$TARGET_PATH" ]]; then
    echo "📁 Creating directory: $TARGET_PATH"
    mkdir -p "$TARGET_PATH"
fi

# Initialize git if not already a repo
if [[ ! -d "$TARGET_PATH/.git" ]]; then
    echo "📦 Initializing git repository..."
    (cd "$TARGET_PATH" && git init)
fi

# Copy framework directories
for dir in ".specify" "templates" "memory" "scripts"; do
    if [[ -d "$SOURCE_DIR/$dir" ]]; then
        echo "📋 Copying $dir..."
        rm -rf "$TARGET_PATH/$dir"
        cp -r "$SOURCE_DIR/$dir" "$TARGET_PATH/$dir"
    fi
done

# Set up agent-specific commands based on selected AI agent
# For Claude: Create .claude/commands/ with atomicspec.* prefixed commands
# For others: Copy from existing agent directories if they exist

if [[ "$AI_AGENT" == "claude" ]]; then
    echo "🤖 Setting up Claude Code commands..."
    mkdir -p "$TARGET_PATH/.claude/commands"

    # Copy command files with atomicspec. prefix, substituting {{AGENT_NAME}}
    # placeholder (v0.3+) with the selected agent. Without this substitution,
    # stamp-lifecycle would receive the literal "{{AGENT_NAME}}" string and
    # exit 5 (provider not in allowlist) -- breaking every command.
    for cmd in specify plan tasks implement analyze analyze-competitors checklist clarify constitution registry taskstoissues cleanup review inventory change; do
        if [[ -f "$SOURCE_DIR/templates/commands/$cmd.md" ]]; then
            sed "s/{{AGENT_NAME}}/$AI_AGENT/g" "$SOURCE_DIR/templates/commands/$cmd.md" \
                > "$TARGET_PATH/.claude/commands/atomicspec.$cmd.md"
        fi
    done
else
    # For other agents, copy from existing agent directories if they exist
    # Accept both "cursor" (shell convention) and "cursor-agent" (Cursor CLI executable
    # name, matches the PyPI atomicspec CLI's AGENT_CONFIG key). They map to the same folder.
    declare -A agent_dirs=(
        ["gemini"]=".gemini"
        ["copilot"]=".github"
        ["cursor"]=".cursor"
        ["cursor-agent"]=".cursor"
        ["windsurf"]=".windsurf"
    )

    agent_dir="${agent_dirs[$AI_AGENT]}"
    if [[ -n "$agent_dir" && -d "$SOURCE_DIR/$agent_dir" ]]; then
        echo "🤖 Copying $AI_AGENT agent configuration..."
        rm -rf "$TARGET_PATH/$agent_dir"
        cp -r "$SOURCE_DIR/$agent_dir" "$TARGET_PATH/$agent_dir"
    fi
fi

# Create specs directory
if [[ ! -d "$TARGET_PATH/specs" ]]; then
    echo "📁 Creating specs directory..."
    mkdir -p "$TARGET_PATH/specs"
fi

# Create specs/_defaults/ with registry files
echo "📋 Setting up Project Defaults Registry..."
mkdir -p "$TARGET_PATH/specs/_defaults"

# Copy registry template files
if [[ -f "$SOURCE_DIR/templates/registry-template.yaml" ]]; then
    cp "$SOURCE_DIR/templates/registry-template.yaml" "$TARGET_PATH/specs/_defaults/registry.yaml"
fi
if [[ -f "$SOURCE_DIR/templates/registry-changelog-template.md" ]]; then
    cp "$SOURCE_DIR/templates/registry-changelog-template.md" "$TARGET_PATH/specs/_defaults/changelog.md"
fi
if [[ -f "$SOURCE_DIR/templates/registry-readme-template.md" ]]; then
    cp "$SOURCE_DIR/templates/registry-readme-template.md" "$TARGET_PATH/specs/_defaults/README.md"
fi

# Create a basic .gitignore if it doesn't exist
if [[ ! -f "$TARGET_PATH/.gitignore" ]]; then
    echo "📝 Creating .gitignore..."
    cat > "$TARGET_PATH/.gitignore" << 'EOF'
# Dependencies
node_modules/
vendor/
.venv/
venv/

# Build outputs
dist/
build/
*.egg-info/

# Environment
.env
.env.local
.env.*.local

# IDE
.idea/
.vscode/
*.swp
*.swo

# OS
.DS_Store
Thumbs.db

# Logs
*.log
logs/
EOF
fi

echo ""
echo "✅ Atomic Spec initialized successfully!"
echo ""
echo "📋 Next steps:"
echo "   1. cd \"$TARGET_PATH\""
echo "   2. git checkout -b 001-your-feature-name"
echo "   3. Run: /atomicspec.specify \"Your feature description\""
echo ""
echo "📚 Available commands:"
echo "   /atomicspec.specify   - Create feature specification"
echo "   /atomicspec.plan      - Create implementation plan"
echo "   /atomicspec.tasks     - Generate atomic task files"
echo "   /atomicspec.implement - Execute tasks (then visual + conformance review)"
echo "   /atomicspec.review    - Review a built feature in a fresh context (v0.6)"
echo "   /atomicspec.inventory - Build/refresh the project inventory (v0.6)"
echo "   /atomicspec.change    - Small bug fix or change inside a feature (v0.6)"
echo "   /atomicspec.implement - Execute with Context Pinning"
echo "   /atomicspec.registry  - Discover and populate Project Defaults Registry"
echo "   /atomicspec.cleanup   - Detect and remove orphaned code"
echo ""
