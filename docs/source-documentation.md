# Assembly documentation comments

Keep `;;;` comments beside the routines they describe. They document the
implemented interface: purpose, inputs, outputs, errors, dependencies, and
side effects. The wiki provides guides and broader explanations; it should
link to source contracts rather than duplicate their implementation details.

Use this layout, omitting fields that do not apply:

```asm
;;; ROUTINE
;;;
;;; Brief description of the routine and its side effects.
;;;
;;; Dependencies: OTHER_ROUTINE
;;;
;;; Entry:   X = Address of the input buffer.
;;;          Y = Maximum input length.
;;;
;;; Exit:    D = Number of bytes processed.
;;;         CC = Carry clear on success.
;;;
;;; Error:   B = Error code.
;;;         CC = Carry set on error.
;;;
;;; Preserves: X, Y, and U.
;;;
;;; Notes: Additional constraints or caller responsibilities.
```

Use `Syntax:`, `Function:`, `Parameters:`, `Options:`, and `Examples:` for
command documentation; use `Code:` for terminal control sequences. Use
`Dependencies:` for assembly routines called by the documented routine.
System calls can be described in the purpose or notes when relevant.

Start each nonblank documentation line with `;;; ` and use `;;;` for blank
separators. Align register names on their right edge and align the equals
signs. Wrap prose at 79 columns including the comment prefix. Indent wrapped
register descriptions under the description. Preserve meaningful indentation
in assembly examples, tables, and diagrams; do not reflow them as prose.
Decorative semicolon separators and archived sources do not need conversion.

Write register contracts from the code. An output register is not preserved;
state carry and zero flags separately when they form part of the result.
Describe pointer direction, buffer capacity, termination, and overlap rules
when applicable. Do not infer C-library semantics from an assembly routine's
name. Check dependency names against actual call targets.

Documentation-only changes must leave instructions, directives, labels, and
data unchanged. The assembly formatter preserves full-line comments, so
review `;;;` formatting separately from instruction formatting.
