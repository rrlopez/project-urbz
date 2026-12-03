# ADR-0004: Open-world chunk streaming with seamless cutaway interiors

## Context
docs/design/UGNAYAN_world_layout.md specifies an open world of districts (e.g. Bagong Look, Tabing-Ilog) that streams with no loading screens, and interiors that cut away rather than load separately.

## Decision
Build world streaming as chunked loading/unloading of district content around the player, with interiors as cutaway views of the same streamed scene rather than separate loaded levels.

## Consequences
No loading screens between areas or into interiors. Streaming and interior mechanics get their own spec cards (world-streaming, interiors) before implementation, per world_layout.md.
