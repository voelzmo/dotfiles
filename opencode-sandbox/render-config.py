#!/usr/bin/env python3
"""Prints the global OpenCode config with the sandbox overrides applied.

Usage: render-config.py <overrides.json>

Providers, models, agents and policies stay as configured globally. MCP servers are dropped: they would
run inside the sandbox, together with their credentials.
"""
import json
import os
import sys
from pathlib import Path


def scan(text, on_code):
    """Copies text, passing every character outside of JSON strings to on_code(text, i) -> (chunk, next_i)."""
    out, i, in_string = [], 0, False
    while i < len(text):
        c = text[i]
        if in_string:
            out.append(text[i : i + 2] if c == "\\" else c)
            i += 2 if c == "\\" else 1
            in_string = c != '"'
        elif c == '"':
            out.append(c)
            i += 1
            in_string = True
        else:
            chunk, i = on_code(text, i)
            out.append(chunk)
    return "".join(out)


def drop_comment(text, i):
    if text.startswith("//", i):
        end = text.find("\n", i)
        return "", len(text) if end < 0 else end
    if text.startswith("/*", i):
        end = text.find("*/", i + 2)
        return "", len(text) if end < 0 else end + 2
    return text[i], i + 1


def drop_trailing_comma(text, i):
    if text[i] == ",":
        rest = text[i + 1 :].lstrip()
        if rest[:1] in ("}", "]"):
            return "", i + 1
    return text[i], i + 1


def parse_jsonc(text):
    return json.loads(scan(scan(text, drop_comment), drop_trailing_comma))


def main():
    config_dir = Path(os.environ.get("XDG_CONFIG_HOME") or Path.home() / ".config") / "opencode"
    candidates = [config_dir / "opencode.jsonc", config_dir / "opencode.json"]
    source = next((p for p in candidates if p.exists()), None)
    config = parse_jsonc(source.read_text()) if source else {}

    config.pop("mcp", None)
    config.update(json.loads(Path(sys.argv[1]).read_text()))
    json.dump(config, sys.stdout, indent=2)
    print()


if __name__ == "__main__":
    main()
