; Overrides the built-in markdown folds query (no ";; extends", so this file wins).
; Sections are not trimmed, so a folded heading takes its trailing blank line with it
; and folded headers sit on consecutive lines. Code blocks and lists stay trimmed.
((section) @fold)

([
  (fenced_code_block)
  (indented_code_block)
  (list_item
    (list))
] @fold
  (#trim! @fold))

(section
  (list) @fold
  (#trim! @fold))
