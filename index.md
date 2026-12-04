# Free Agentic AI Home Lab

> **Read the full story & discussion on LinkedIn:** [Learning Agentic AI Without a Paid Subscription — Claude Code, Cline, and Free Models](https://www.linkedin.com/posts/barak810_agenticai-cline-homelab-ugcPost-7534642220742680579-gbQ7/)

This repository contains lightweight rules, ignore patterns, and diagnostic scripts for running a **$0 Agentic AI home lab** using [Cline](https://cline.bot/) (and optionally Claude Code) with free cloud model tiers—without needing heavy local GPU/RAM or another paid subscription.

---

## Repository Structure

```text
free-agentic-ai/
├── .clinerules/
│   ├── 01-workflow.md          # Short Plan -> Act guardrails to save free requests
│   ├── 02-python-lab.md        # Python lab conventions and targeted testing rules
│   └── 03-resource-budget.md   # Token and local-resource conservation rules
├── .clineignore                # Prevents the agent from reading large logs/dependencies
├── .gitignore                  # Standard Git exclusions (never commit API keys!)
└── index.md                    # Repository overview and quick-start guide
```

*(PowerShell helper scripts for testing API connectivity, listing active models, and checking OpenRouter daily quotas will also be added here.)*

---

## Why This Setup?

* **No Local Model Overhead:** Uses remote free-tier APIs so your PC's RAM stays free for your actual development work.
* **Clean Separation from Work:** Keeps personal courses, home-lab experiments, and side projects completely separate from company-managed Claude Code subscriptions.
* **Token & Quota Economy:** Free tiers have strict daily and per-minute limits. Pairing Cline with focused `.clinerules` keeps sessions running longer on a single free account.

---

## Quick Start

### 1. Choose a Free Model Provider
Make sure the model you pick supports **tool calling** (avoid audio, transcription, image, or embedding models for your main coding agent):

* **Cline Built-In Free Tier:** Install the [Cline Desktop app or VS Code extension](https://cline.bot/), sign in, and select the free option during onboarding.
* **OpenRouter ([openrouter.ai/models?variant=free](https://openrouter.ai/models?variant=free)):** Create a free API key. Models like `baidu/ernie-5.5-flash-preview:free` and `nvidia/nemotron-3.5-super-vl:free` offer large context windows (~1M tokens).
* **Google AI Studio ([aistudio.google.com](https://aistudio.google.com/)):** Generate a free API key from the dashboard (e.g., `gemini-3.6-flash`).
* **Groq ([console.groq.com/keys](https://console.groq.com/keys)):** Useful as a fast free backup when other providers hit rate limits.

### 2. Apply the Guardrails
Copy `.clinerules/` (and `.clineignore` if supported by your installed Cline version) into your project workspace to keep the agent focused on small, targeted edits and relevant tests instead of burning free requests on full-file rewrites.

### 3. Install Reusable Agent Skills
You can add reusable skills directly from your terminal without spending LLM tokens:

```bash
# SQL Server Execution Plan Review skill (by barak810)
npx skills add barak810/sqlserver-plan-review --skill sqlserver-plan-review -a cline --copy

# Concise agent responses
npx skills add JuliusBrussee/caveman --skill caveman -a cline --copy
```

---

## Related Links

* **LinkedIn Post:** [View post & join the discussion](https://www.linkedin.com/posts/barak810_agenticai-cline-homelab-ugcPost-7534642220742680579-gbQ7/)
* **Author:** [Barak — Data Engineer & SQL Server Performance Tuning Specialist](https://www.linkedin.com/in/barak810)
* **SQL Server Plan Review Skill:** [github.com/barak810/sqlserver-plan-review](https://github.com/barak810/sqlserver-plan-review)