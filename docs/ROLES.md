# Role responsibilities

| Role | Allowed | Not allowed without explicit approval |
|---|---|---|
| Director (human) | Game direction, design/art lock, budgets, go/no-go | N/A |
| Manager | Read project, audit tools, plan, dispatch, run verified editor tools, collect QA | Assume MCP/CLI connection, bypass gates, redefine locks |
| Coding worker (CLI) | Source code, test code, build/CI scripts, text configs in allowlist | Art direction, creative approval, unverified scene editing, merge protected branch |
| Creative/Editor lane | Art research, asset production, imported scene/visual changes via native tools | Change established visual direction, overwrite canonical assets |
| QA role | Read/execute tests, capture evidence, write reports | Self-approve missing tests, tamper with implementation scope |
| Integrator | Merge QA-passed work to staging, validate build, publish artifact per permission | Force-push, main release or external publication without approval |

Role is not the same as agent. A Manager can perform QA in a small team but must keep QA criteria and evidence independent of the worker's claims.
