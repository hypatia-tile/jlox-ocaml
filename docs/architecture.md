# Architecture

This document describes the **current** implementation. The original proposal is
preserved in [architecture-initial.md](architecture-initial.md).

## Status

At environment bootstrap, only the driver skeleton and diagnostic helpers exist.
As modules land, this file is updated to match the code.

## Pipeline (target)

See the initial architecture for the intended parse → resolve → eval flow. The
implemented module list and invariants will be expanded at each milestone.
