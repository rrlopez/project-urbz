# ADR-0003: Direct movement with keyboard or controller

## Context
The design brief specifies WASD/arrow or controller movement, not click-to-move, with every menu focus-navigable.

## Decision
Player is a CharacterBody3D moved directly via InputMap actions (move_up/down/left/right, run, etc.). No click-to-move or point-and-click navigation. NPCs use the navmesh; the player does not.

## Consequences
InputMap actions are the only input surface (no raw key codes in code). Every menu must support keyboard/controller focus navigation, verified during review.
