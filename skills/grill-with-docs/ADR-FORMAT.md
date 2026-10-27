# ADR Format

ADRs live in `docs/adr/` and use sequential numbering: `0001-slug.md`, `0002-slug.md`, etc.
Create the directory lazily - only when the first ADR is needed.

## Template

```md
# {Short title of the decision}

{1-3 sentences: what's the context, what did we decide, and why.}
```

That's it. An ADR can be a single paragraph. The value is in recording *that* a decision was made and *why* - not in filling out sections.

## Optional sections

Only include these when they add genuine value. Most ADRs won't need them.

- **Status** frontmatter (`proposed | accepted | deprecated | superseded by ADR-NNNN`) - useful when decisions are revisited
- **Considered Options** - only when the rejected alternatives are worth remembering
- **Consequences** - only when non-obvious downstream effects need to be called out

## Numbering

Scan `docs/adr/` for the highest existing number and increment by one.

## Easily-missed candidates

The offer gate (hard to reverse, surprising without context, the result of a real trade-off) lives in the skill and is applied before this file loads.
The categories below are the ones that pass the gate but tend to go unoffered:

- **Deliberate deviations from the obvious path** - anything a reasonable reader would assume the opposite of. These stop the next engineer from "fixing" something that was deliberate.
- **Constraints not visible in the code** - compliance limits, partner-contract latency budgets, forbidden vendors.
- **Non-obvious rejections** - if you considered GraphQL and picked REST for subtle reasons, record it; otherwise it gets re-proposed in six months.
- **Boundary no-s** - "other contexts reference Customer by ID only." The explicit no-s are as valuable as the yes-s.
