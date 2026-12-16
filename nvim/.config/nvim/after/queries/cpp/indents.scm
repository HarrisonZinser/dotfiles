; extends

; Add namespace indentation support for C++
; This fixes indentation inside namespace blocks which was missing
; from the default TreeSitter C++ indent queries

; Namespace body should be indented
((namespace_definition
  body: (declaration_list)) @indent.begin)

; Closing brace of namespace should dedent
(namespace_definition
  body: (declaration_list
    "}" @indent.end))

; Also mark the closing brace as a branch point for proper alignment
(namespace_definition
  body: (declaration_list
    "}" @indent.branch))
