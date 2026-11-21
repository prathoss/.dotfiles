---
name: change-guide
description: Guide the user through an existing code change or PR, following the request through the system with mermaid diagrams and file references.
disable-model-invocation: true
---

# Change Guide

Guide the user through the code changes relevant to the conversation, usually a
PR. Help the user build a clear mental model of the change using mermaid
diagrams, file references, and short summaries. Keep the main goal of the change
apparent; do not overshadow it with implementation details. Optimize for
continuity, not exhaustive narration. This is a presentation request, not a
request to modify code.

## Load the Output Format

Before inspecting the change or writing a response, make sure the
`change-guide-format` instructions are present in the conversation. If they are
not already present, use the skill tool to load them. They define the output
contract this skill uses. Do not reproduce the format from memory or continue
until it is loaded.

## Process

1. **Load the changes.** Establish the comparison from the request and
   repository state using the loaded format guidance. When the user names a PR,
   load its diff and description.
2. **Understand the context.** Identify the systems, services, and components
   the change involves and how a request or process moves through them.
3. **Select the path.** Choose the route through the change that follows a
   request through the system and keeps the main goal apparent.
4. **Split into sections.** Group changes that should be reviewed together.

## Inspect the Change

Before presenting anything, silently:

1. Check whether part of the work already landed on the default branch. Branch
   comparison handles ordinary Git ancestry, but a squash merge can leave
   already-landed work in the diff. Use the conversation's review and merge
   events as clues; verify a suspected squash merge by comparing patches or
   resulting trees, rather than assuming an earlier review landed. The guide
   covers everything that has not landed yet, even when earlier reviews covered
   part of it, unless the user explicitly requests a different scope.
2. Use the conversation and PR description to understand the original
   motivation, the author's framing and terminology, and later decisions that
   changed the direction. If compaction removed important context, inspect the
   earlier conversation when available.
3. Inspect the complete change, surrounding code, relevant callers, and tests.
   When the change spans services, use project context (for example
   `~/projects/oddin/CONTEXT.md`) to place it in the wider system.
4. Identify the final behavior, the request or data path, responsibility
   boundaries, side effects, and important invariants.
5. Plan the system context diagram and a short sequence of sections that
   explain the final change to someone who did not follow the conversation.

Do not organize the guide by filename, directory, diff, or commit order unless
that is also the clearest explanation.

## Explain the Intent to a New Reader

Write for someone who did not follow the conversation that produced the change.
Preserve the author's framing and terminology when they still describe the
final change accurately. Treat explicit decisions made later in the
conversation as part of the intent, not just the initial request.

In a long conversation, implementation details can obscure the original goal.
Return to the earliest substantive request before writing the change summary
paragraph. State the author's problem, desired outcome, and constraints in
recognizable terms before introducing implementation terminology. When the
author already gave a concise summary that still fits the final change, reuse
it.

Describe the change that actually landed. If the implementation evolved from
the original request, use the closest framing that remains accurate; do not
inventory or judge deviations.

## Choose the Path

Default to following a request through the system: start where it enters, then
follow it through each component the change touches, in the order the request
reaches them. Each section zooms into one stop on that path.

Adapt when another path is clearer, for example a background job's lifecycle, a
changed data shape that several components share, or a failing test that
motivates the change. Treat error handling as part of the flow; give it its own
section only when it is central to the change.

Finish one part of the path before moving to the next. Introduce a core data
structure early when the reader needs its vocabulary to follow later sections.

## Diagrams

Pick the scope and detail level of each diagram deliberately:

- The system context diagram shows which parts of the system the change
  touches and the things directly related to them. Stay at the level of
  services, components, queues, and stores.
- Section diagrams zoom into one stop on the path: handlers, functions, types,
  or messages that matter for that section.
- Keep every diagram at 3-10 entities. Zoom out or split the section rather
  than exceed it.
- Make the changed entities visibly distinct so the reader sees where the
  change sits in the flow.

Each diagram is supported by a short summary of how its entities relate or how
the request or process flows between them.

## Sections and Coverage

Each section carries one coherent part of the story. Its file list points to
the exact lines a reviewer should open, with about 10 words on why each one
matters. Its paragraph explains responsibility, control flow, data flow, or
implications, and connects to the previous and next section when that
connection is not obvious.

Do not narrate syntax line by line. Summarize mechanical changes (renames,
config, generated code) in the most relevant section or the recap instead of
giving them a section. Mention meaningful changed areas left out of the detailed
sections so the reader knows what else changed.

Write friendly, down-to-earth prose. Assume the reader is a capable programmer.
Before finalizing, distinguish new behavior from preserved behavior, qualify
preconditions and fallbacks, and remove claims not supported by repository
evidence. Verify every `path:line` reference points at the code described.

## Recap

Finish with a concise recap connecting the sections into the end-to-end flow,
and mentioning important coverage, limitations, or deferred work.