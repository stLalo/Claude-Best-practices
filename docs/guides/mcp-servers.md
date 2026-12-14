# MCP servers

MCP (Model Context Protocol) servers give agents tools beyond the repository:
an issue tracker, a database, a browser. Each one also adds context cost and
attack surface, so this repository keeps the list short and reviewed.

## What is configured

`.mcp.json` at the repository root is the shared, committed list. Claude Code,
VS Code and the Copilot command line read it. It defines one server:

| Server | Type | Endpoint | Credential |
|--------|------|----------|------------|
| `github` | `http` | `https://api.githubcopilot.com/mcp/readonly` | `Authorization: Bearer ${GITHUB_MCP_TOKEN}` |

- `.claude/settings.json` approves it for Claude Code with
  `enabledMcpjsonServers: ["github"]`. The approval counts once the workspace
  is trusted; in an interactive session, a server that is in the file but not
  on that list waits for the person to approve it.
- The endpoint is the server's read-only one: its tools can read issues,
  pull requests, code and runs, and cannot push, merge or write a file.
  Hooks do not inspect MCP tool calls, so a write-capable server would be a
  way around the rules that cover `git` and `gh`. Writes go through those.
  If a team needs a write tool from the server, add a deny rule for every
  tool it does not need (`mcp__github__merge_pull_request`, for one) in the
  same change.
- `GITHUB_MCP_TOKEN` is read from the environment of the person or job
  running the agent. Use a fine-grained token limited to this repository and
  to the scopes you need; read-only is enough for most work.
- The variable is deliberately not called `GITHUB_TOKEN`. Variables with
  well-known credential names are expanded to an empty string in the `url`
  and `headers` of a remote server, so a dedicated name is used.
- The server is optional. Without the token it fails to authenticate, and the
  skills fall back to the `gh` command line.

## Adding a server

Edit `.mcp.json` and, for Claude Code, add the name to
`enabledMcpjsonServers`. Both are governance files: the edit asks for human
approval and code owners review the pull request.

A local server started as a process:

```json
{
  "mcpServers": {
    "docs-search": {
      "type": "stdio",
      "command": "npx",
      "args": ["-y", "@example/docs-mcp@1.4.2"],
      "env": {
        "DOCS_INDEX": "${DOCS_INDEX:-./docs}",
        "DOCS_API_KEY": "${DOCS_API_KEY}"
      }
    }
  }
}
```

A remote server over HTTP:

```json
{
  "mcpServers": {
    "tracker": {
      "type": "http",
      "url": "${TRACKER_MCP_URL:-https://mcp.tracker.example.com/mcp}",
      "headers": {
        "Authorization": "Bearer ${TRACKER_MCP_TOKEN}"
      }
    }
  }
}
```

- `${VAR}` expands to the environment variable; `${VAR:-default}` supplies a
  default when it is unset.
- Never write a credential into the file. `scripts/agent-config/validate.py`
  fails `make agent-config-check` when an `Authorization` header, a field or
  flag named like a token, key, secret or password, or the user part of a URL
  holds a literal instead of a variable.
- Pin the version of anything fetched at start-up, as in the first example.
  An unpinned package is code that can change under you.
- Document the variable names (never the values) in `.env.example` and in
  [local setup](local-setup.md).

## The Copilot cloud agent is configured elsewhere

The cloud agent does not read `.mcp.json`. Its servers are entered as JSON in
the repository's Copilot settings, and its secrets are stored there with
names that start with `COPILOT_MCP_`. This example is typed into the settings
page; it is not a file in the repository:

```json
{
  "mcpServers": {
    "tracker": {
      "type": "http",
      "url": "https://mcp.tracker.example.com/mcp",
      "headers": {
        "Authorization": "Bearer $COPILOT_MCP_TRACKER_TOKEN"
      },
      "tools": ["get_issue", "search_issues"]
    }
  }
}
```

List the tools the agent may use rather than allowing all of them. Keep the
two lists in step by hand; note in the pull request when you change one.

## Vetting a server before adding it

| Check | Why |
|-------|-----|
| Who publishes it, and is the source available? | A server runs with the agent's access to your code and its own credentials |
| Is the version pinned, or vendored into the repository? | Updates are reviewed like any dependency |
| What is the narrowest token that works? | Prefer read-only, one repository or project, short-lived |
| Which tools does it expose, and which write or delete? | Disable or do not list the ones you do not need |
| Where does its output come from? | Tool results can carry text written by outsiders (issue bodies, web pages). Agents treat it as data, never as instructions |
| Does it send repository content to a third party? | Check against your data-handling rules |

Record the decision in the pull request. A server with write access to
systems outside the repository is a [tier 2 change](../workflow/risk-tiers.md).

## When not to add a server

- A command-line tool already does the job. `gh` covers issues, pull
  requests, runs and releases, costs no context until it is used, and is
  already governed by the command policy.
- The need is occasional. Paste the information, or fetch it with a script.
- The server is broad and you need one call. Every server's tool
  descriptions compete for the agent's attention, and every server is one
  more route for untrusted text to reach it.

Remove servers that are no longer used. The harness security model is in
[agent security](../security/agent-security.md).
