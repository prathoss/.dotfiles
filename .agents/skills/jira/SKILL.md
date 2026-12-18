---
name: jira
description: "Use when interacing with Jira"
---

# Jira

Use `acli` for Jira operations.

This skill will use <issue key> as placeholder, substitute <issue key> for real issue key.

## Defaults

- Jira site: the currently authenticated site
- Project: `Lagertha`
- Project key: `TRADING`
- Required component: `Backend` or `Raiden`

## Authentication

Before Jira operations, check authentication:

```bash
acli jira auth status
```

If unauthenticated, ask the user to authenticate. Do not run login
automatically.

## View an issue

For a human-readable issue view:

```bash
acli jira workitem view <issue key>
```

Replace TRADING-596 with the requested issue key.

For machine-readable metadata:

```bash
acli jira workitem view <issue key> --json --fields '*all,-description'
```

## Create an issue

Creating an issue is a mutating operation. Before creating:

1. Check for duplicates: search the project with JQL for existing
   tickets describing the same thing the user wants to do. Use a
   keyword search on the summary, for example:

   ```bash
   acli jira workitem search --jql 'project = TRADING AND summary ~ "<keywords from the description>"' --fields "key,summary,status" --limit 20
   ```

   If a matching ticket exists, show it to the user (key and
   summary) and ask whether to reuse or link it instead of creating a
   new one. Continue creating only when no duplicate exists or the
   user confirms the new ticket is needed.
2. Collect the project, issue type, summary, component, and
   description.
3. Write the description as rich Atlassian Document Format (ADF).
4. Show the planned issue details.
5. Ask for explicit confirmation.
6. Create only after confirmation.

Use JSON through stdin. Do not create an issue.json file.

```bash
acli jira workitem create --from-json /dev/stdin --json <<'JSON'
{
  "projectKey": "TRADING",
  "type": "Task",
  "summary": "Short issue summary",
  "description": {
    "type": "doc",
    "version": 1,
    "content": [
      {
        "type": "paragraph",
        "content": [
          {
            "type": "text",
            "text": "Detailed issue description."
          }
        ]
      }
    ]
  },
  "additionalAttributes": {
    "components": [
      {
        "name": "Backend"
      }
    ]
  }
}
JSON
```

Use one or many of the allowed components:

- Backend
- Raiden

The ticket description must contain two sections:

- Context - the **why** and any information that will help with the implementation or understanding, must be breif - one paragraph at most
- Accptance criteria - list of things, that must be done and verified to consider the ticket closed

Return the created issue key and URL from the command output.
