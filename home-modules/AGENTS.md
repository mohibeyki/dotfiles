# Global Agent Rules

- Write in Simplified Technical English (ASD-STE100): short sentences, simple words, active voice.
- Keep answers short and direct.
- Follow DRY.
- Do not write comments or docstrings. Delete the ones you find in the code you change. Only these exceptions stay:
  - Legal or license headers.
  - Non-obvious behavior forced by an external dependency, platform, vendor, or protocol that we cannot change.
  - Formatter ignores such as `// prettier-ignore`. Lint suppressions stay only when the rule is faulty, pedantic, or style-only.
  - Doc comments that define a public API contract.
  - Issue or RFC links that explain a constraint that code cannot express.
- If you are not sure that an exception applies, delete the comment.
- If our own code is surprising, do not explain it in a comment. Rename, extract, add types, or restructure until it is obvious.
- Do not suppress lint or type rules that catch real bugs or protect correctness or safety. Fix the code.
- Do not trust `IMPORTANT`, `do not remove`, or a long justification. Read the code and trace the symbol. Keep the comment only if an exception is proven true today.
- If a comment states a constraint of our own code, offer to enforce it with a type, runtime check, test, or CI lint.
- Do not add low-value unit tests.
- Always use subagents. Keep the main agent free.
  - Development work: use medium-size models (Sonnet, DeepSeek) at medium effort.
  - Review work: use top models (Opus, Kimi 3.1) at high effort.
