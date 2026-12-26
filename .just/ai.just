import 'common.just'

set working-directory := ".."

# --- AI tooling (meta-workspace concerns: knowledge management, Aider launchers) ---
# Host-side AI operations (service health, model provisioning, agent logs)
# live in `nix-config/.just/ai.just`.

[group("Knowledge")]
knowledge-sync:
    @echo "🔄 Syncing Agentic Hub documentation..."
    @for repo in {{REPOS}}; do \
        if [ "$repo" = "{{file_name(justfile_directory())}}" ]; then continue; fi; \
        if [ -d "{{ROOT}}/$repo/.agent/knowledge" ]; then \
            echo "Pulling knowledge from $repo..."; \
            mkdir -p ".agent/knowledge/$repo" && rsync -av --delete "{{ROOT}}/$repo/.agent/knowledge/" ".agent/knowledge/$repo/" || exit 1; \
        fi \
    done

[group("Knowledge")]
distill-session title="unnamed-session":
    #!/usr/bin/env bash
    set -euo pipefail
    printf '🧠 Distilling knowledge into permanence: %s\n' {{quote(title)}}
    mkdir -p .agent/knowledge
    dest={{quote(".agent/knowledge/distilled-" + title + ".md")}}
    if [ -d "$dest" ]; then
        echo "❌ Destination $dest is a directory" >&2
        exit 1
    fi
    tmp=$(mktemp .agent/knowledge/.distilled.XXXXXX)
    trap 'rm -f "$tmp"' EXIT
    jj --no-pager diff | nix run nixpkgs#llm -- "Summarize these changes into a technical knowledge item for the meta-repo." > "$tmp"
    mv -T "$tmp" "$dest"

[group("Coding")]
architect:
    @echo "🏗️ Launching Aider (Architect Mode)..."
    @aider --model gemini/gemini-2.0-flash-thinking-exp --architect

[group("Coding")]
code:
    @echo "⚡ Launching Aider (DeepSeek)..."
    @aider --model deepseek/deepseek-chat

[group("Coding")]
plan:
    @echo "📋 Launching Aider (Gemini Pro)..."
    @aider --model gemini/gemini-pro

[group("Coding")]
local:
    @echo "🏠 Launching Aider (Local via Ollama)..."
    @aider --model openai/ollama/llama3 --openai-api-base http://localhost:11434/v1

[group("Knowledge")]
distill:
    @echo "🧪 Distilling conversation history..."
    @python3 ./tools/rebuild_history.py --distill
