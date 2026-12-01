---
name: ops-architect
description: Design the architecture of a change before the plan - recognise the project in five disjoint read-only contexts, say whether this is something new or a connection to existing infrastructure, build the elements one at a time, and render the diagram. Runs the design-diagram stage of ops-feature; the human may end work on the change here.
disable-model-invocation: true
argument-hint: <change-id> [path to an existing schema]
---
Source `scripts/aidevops-root.sh` once. Every file you produce goes to `$(ado_store_path "changes/<id>/diagrams/<name>")` — nothing of the tool's is written into the project being designed, not even a scratch note. Use that function rather than building the path: it creates the OpenSpec store while its root is still empty, and a document written into `data/` beforehand makes the store impossible to create afterwards.

1. **A schema the human brings is the starting point.** Given one, read it and build the design on its elements; never redraw it from scratch and never replace it with your own proposal. Name the elements it is missing instead of adding them unasked. Where it assumes a component the repository does not have, or a flow the code contradicts, report that as a finding for the human to settle — do not quietly correct it.

2. **Recognise before designing**, in five independent read-only contexts, one per area, all in one turn (Claude: `Explore`; Codex: `explorer`): entry points; data and stores; external integrations; deployment and environment; security and limits. The areas are disjoint on purpose — no context receives another's findings before submitting its own, because the second area would otherwise inherit the first one's frame. None of them may write. If the harness caps concurrency, batch them; every area is covered exactly once.

3. **Classify, out loud, before drawing anything**: is the designed element something entirely new, or a connection to existing infrastructure? Decide from what recognition found, never from how the task was worded — a description is wishful in both directions. A mixed element is named as two pieces; collapsing it into one category always loses one of them. The classification sets both the scope of recognition and the type of diagram.

4. **With something new, lean on documentation, not on memory.** Then recognition may use web search, versioned documentation through Context7 and the installed MCP servers, and every technology decision names its source. With a connection to existing infrastructure the repository is the source of truth and reaching outward imports patterns the project does not use. Where no source is reachable, say so and mark the affected decisions as ungrounded rather than presenting them as documented.

5. **Build the elements one at a time.** Present one element with its responsibility, its dependencies on already accepted elements, and why it exists; then wait. Never generate the whole diagram in one step: an image that looks coherent is not questioned, so no element in it was decided. A rejected element stops progress until it is settled, and rejecting it does not invalidate what was accepted before.

6. **Choose the diagram type and justify it**, offered as options to pick through the harness's own option picker, recommendation first:
   - sequence — the request flow, when the structure is known and what is new is the path through it;
   - components — the static structure, when the thing is new and what exists has not been decided yet;
   - C4 levels — when context, containers and components do not fit one readable image; say which levels will exist.

7. **Style.** The sequence diagram is PlantUML and follows the established pattern by value, not by adjective: participants grouped by deployment unit with the technology named under the participant, a title describing the flow and the scope of changes, lines `#181818`, lifelines `#E2E2F0`, group backgrounds from `#E8F0FE`, `#FFF3E0`, `#EEF7EE`, `#FDF6F6`, `#F4F4F4`, `sans-serif` at 12 and 14. Component diagrams and C4 levels have no source pattern, so the first time one is used you present the proposed style for approval before drawing — never adopt a convention of your own silently.

8. **Render.** Write the source, then `plantuml -tsvg <source>`, falling back to `docker run --rm -v "<dir>:/data" plantuml/plantuml -tsvg /data/<name>`. Then `bash "$ROOT/scripts/docs-fresh.sh" "<dir>" --stamp` to record the digest of the source the image came from, and `bash "$ROOT/scripts/docs-fresh.sh" "<dir>"` to confirm the binding — the check only reads the stamp, so without writing it the first render reports a missing stamp. With neither renderer available: the source stays written, you say which tool is missing, and the stage counts as done, because the design is what the stage produces and the image only presents it.

9. **Finish.** Report the classification, the accepted elements, the diagram type with its reason, and the paths of the source and the image. The human may end work on the change here: do not move to the plan until they say so. If they want the diagram in their own repository, give them the paths to copy and leave the copying to them.

When a decision belongs to the human, give one recommendation with its premise and the rest as options to pick through the harness's own option picker, recommendation first - never a wall of prose they have to answer in their own words. Where no picker exists, a short numbered list carries the same options.
