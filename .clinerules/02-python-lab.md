---
paths:
  - "**/*.py"
  - "pyproject.toml"
  - "pytest.ini"
  - "requirements*.txt"
---

# Python & Lab Testing

- Prefer simple, typed, standalone functions.
- Prefer the standard library and existing dependencies.
- Do not install dependencies without approval.
- Never hardcode, read or print secrets.
- Reference credentials through environment variables or local `.env` (gitignored).
- Mock external LLM/API calls in unit tests.
- Run live API tests only with explicit approval.
- Set timeouts and bounded retries for external requests.
- Use targeted pytest commands:
  python -m pytest tests/test_sample.py -k test_name -q --tb=short
- Validate changed behavior with focused tests.
- Never weaken tests to hide failures.
