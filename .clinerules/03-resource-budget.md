# Resource & API Budget

- Use only user-approved free-tier models and services.
- Never switch to paid models or providers automatically.
- Stop on quota or rate-limit errors and report the issue.
- Do not repeatedly retry failed API requests.
- Aim for at most 5 tool calls per simple task.
- Pause before exceeding 10 tool calls per task.
- Batch related operations when safe and practical.
- Limit command output to relevant results.
- Avoid parallel agents and background processes.
- Do not run local LLMs, Docker or heavy services.
- Use only MCP servers required for the current task.
- Never access credential stores, .env files or customer data.
- Request approval before external network operations.
- Keep explanations and final summaries concise.
