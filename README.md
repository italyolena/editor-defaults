# editor-defaults

Shared editor defaults for indentation and whitespace, expressed once in
`.editorconfig` and audited by two small shell scripts. The rules live in one
place because per-language indentation drifts: Go wants tabs, JSON wants two
spaces, and Markdown should keep trailing whitespace. Keeping the source of
truth in a single file makes that drift reviewable in a diff.

## Behaviour

- `[*]` sets the baseline: UTF-8, LF endings, four-space indent, final newline.
- Overrides narrow the baseline by glob; the last matching section wins, which
  mirrors how most editors resolve overlapping patterns.
- `*.go` and `Makefile` switch to tabs; `*.{js,ts,json,yml}` drop to two spaces.
- Markdown keeps trailing whitespace, since two trailing spaces are a hard break.
- `config/editor-rules.json` mirrors the rules for tooling that cannot parse the
  INI dialect.

## Edge cases

- Sections are matched in file order, so a later broad glob can undo an earlier one.
- Duplicate section headers are rejected rather than merged.
- Keys outside the allowlist in `bin/ec-check.sh` are reported.
- `bin/ec-report.sh` treats `*` as matching `/`, which is looser than the spec.

## Usage

```sh
bin/ec-check.sh                  # audit .editorconfig
bin/ec-report.sh src/handler.ts  # resolved settings for one path
```

Resolved settings for a TypeScript file:

```text
charset=utf-8
end_of_line=lf
indent_style=space
indent_size=2
insert_final_newline=true
trim_trailing_whitespace=true
```

## Caveats

The validator checks structure, not intent: it cannot tell whether a glob is
useful, only whether it is well formed. Exit codes are `0` clean, `1` problems,
`2` missing configuration file.

## Tests

```sh
bash tests/test_scripts.sh
```
