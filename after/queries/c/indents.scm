; extends

; Add namespace indentation support for C files
; While namespaces are not standard C, some C codebases use similar patterns
; or may be compiled as C++ with namespace-like constructs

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
