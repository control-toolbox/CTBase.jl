"""
A field of the display of an exception: its label, its text (one element per line) and its
colour (`:yellow` for warnings, `:green` for expected values and hints, `:default`
otherwise). The type is concrete, so that a program compiled with `juliac --trim` can
display an exception.
"""
const _Field = Tuple{String,Vector{String},Symbol}

"""
$(TYPEDSIGNATURES)

Text of the value of a field, one element per line.

# Arguments
- `value`: The value of the field.

# Returns
- `Vector{String}`: The lines of its text, at least one.
"""
_lines(value) = String.(split(string(value), '\n'))

"""
$(TYPEDSIGNATURES)

Text of a symbol as Julia shows it (`:a`, `:(==)`, `Symbol("a b")`), written without
`repr`, which `juliac --trim` cannot compile for a symbol.

# Arguments
- `s::Symbol`: The symbol.

# Returns
- `String`: The same text as `repr(s)`.
"""
function _symbol_text(s::Symbol)
    name = String(s)
    name in (":", "::", ":=", "=", "==", "===", "=>") && return ":(" * name * ")"
    if Base.isidentifier(s) || (Base.isoperator(s) && !startswith(name, '\''))
        return ":" * name
    end
    return "Symbol(" * repr(name) * ")"
end

"""
$(TYPEDSIGNATURES)

Text of a description as Julia shows a tuple of symbols: `(:a, :b)`, `(:a,)`, `()`.

# Arguments
- `description::Tuple{Vararg{Symbol}}`: The description.

# Returns
- `String`: The same text as `string(description)`.
"""
function _description_text(@nospecialize(description::Tuple{Vararg{Symbol}}))
    texts = String[]
    for i in 1:nfields(description)
        push!(texts, _symbol_text(getfield(description, i)::Symbol))
    end
    return "(" * join(texts, ", ") * (length(texts) == 1 ? ",)" : ")")
end

"""
$(TYPEDSIGNATURES)

Names of symbols, separated by commas.

# Arguments
- `symbols::Tuple{Vararg{Symbol}}`: The symbols.

# Returns
- `String`: The names, as in `"Plots, Makie"`.
"""
function _join_symbols(@nospecialize(symbols::Tuple{Vararg{Symbol}}))
    names = String[]
    for i in 1:nfields(symbols)
        push!(names, String(getfield(symbols, i)::Symbol))
    end
    return join(names, ", ")
end

"""
$(TYPEDSIGNATURES)

Format a diagnostic tag for `AmbiguousDescription` display, expanding shorthand tags into human-readable messages.

# Arguments
- `diagnostic::String`: The diagnostic tag (e.g., "empty catalog", "unknown symbols", "no complete match").

# Returns
- `String`: The expanded human-readable message.

# Notes
- Unknown tags are returned unchanged.
"""
function _format_diagnostic(diagnostic::String)
    if diagnostic == "empty catalog"
        return "Empty catalog — no descriptions available"
    elseif diagnostic == "unknown symbols"
        return "Unknown symbols — none of the requested symbols appear in any available description"
    elseif diagnostic == "no complete match"
        return "No complete match — no description contains all symbols"
    else
        return diagnostic
    end
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `IncorrectArgument` display.

# Arguments
- `e::IncorrectArgument`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.
  Colors are `:yellow` for warnings, `:green` for expected values, `:default` otherwise.

# Notes
- Only includes fields that are not `nothing`.
"""
function _build_primary_pairs(e::IncorrectArgument)
    pairs = _Field[]
    !isnothing(e.got) && push!(pairs, ("Got", _lines(e.got), :yellow))
    !isnothing(e.expected) && push!(pairs, ("Expected", _lines(e.expected), :green))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `PreconditionError` display.

# Arguments
- `e::PreconditionError`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.

# Notes
- Only includes fields that are not `nothing`.
"""
function _build_primary_pairs(e::PreconditionError)
    pairs = _Field[]
    !isnothing(e.reason) && push!(pairs, ("Reason", _lines(e.reason), :default))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `NotImplemented` display.

# Arguments
- `e::NotImplemented`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.

# Notes
- Only includes fields that are not `nothing`.
"""
function _build_primary_pairs(e::NotImplemented)
    pairs = _Field[]
    !isnothing(e.required_method) &&
        push!(pairs, ("Method", _lines(e.required_method), :default))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Lines of text showing numbered issues, each followed by its context and its hint, if any.

# Arguments
- `issues::Vector{Issue}`: The issues to show.

# Returns
- `Vector{String}`: One element per line to print.
"""
function _issue_lines(issues::Vector{Issue})
    lines = String[]
    for (k, issue) in enumerate(issues)
        number = "$k. "
        indent = " "^length(number)
        text = String.(split(rstrip(issue.msg), '\n'))
        push!(lines, number * first(text))
        isnothing(issue.context) || push!(text, "Context: " * issue.context)
        isnothing(issue.suggestion) || push!(text, "Hint: " * issue.suggestion)
        for entry in text[2:end], line in split(entry, '\n')
            push!(lines, indent * line)
        end
    end
    return lines
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `ParsingError` display.

# Arguments
- `e::ParsingError`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.

# Notes
- Only includes fields that are not `nothing`.
"""
function _build_primary_pairs(e::ParsingError)
    pairs = _Field[]
    !isnothing(e.location) && push!(pairs, ("Location", _lines(e.location), :default))
    isempty(e.issues) || push!(pairs, ("Issues", _issue_lines(e.issues), :default))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `AmbiguousDescription` display.

# Arguments
- `e::AmbiguousDescription`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.

# Notes
- The `candidates` field gives one line per candidate.
- Only includes fields that are not `nothing` or empty.
"""
function _build_primary_pairs(e::AmbiguousDescription)
    pairs = _Field[]
    !isnothing(e.diagnostic) &&
        push!(pairs, ("Diagnostic", _lines(_format_diagnostic(e.diagnostic)), :yellow))
    push!(pairs, ("Requested", [_description_text(e.description)], :default))
    candidates = e.candidates
    if !isnothing(candidates) && !isempty(candidates)
        push!(pairs, ("Available", candidates, :default))
    end
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `ExtensionError` display.

# Arguments
- `e::ExtensionError`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Single tuple with the missing dependencies.

# Notes
- Always includes the `Missing` field with joined `weakdeps`.
"""
function _build_primary_pairs(e::ExtensionError)
    return _Field[("Missing", _lines(_join_symbols(e.weakdeps)), :yellow)]
end

"""
$(TYPEDSIGNATURES)

Build primary field `(label, lines, color)` tuples for `SolverFailure` display.

# Arguments
- `e::SolverFailure`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.

# Notes
- Only includes fields that are not `nothing`.
"""
function _build_primary_pairs(e::SolverFailure)
    pairs = _Field[]
    !isnothing(e.retcode) && push!(pairs, ("Retcode", _lines(e.retcode), :yellow))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build secondary field `(label, lines, color)` tuples for generic `CTException` display.

# Arguments
- `e::CTException`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples for
  `Context` and `Hint` (from `suggestion`) fields.

# Notes
- Only includes fields that exist and are not `nothing`.
- `Hint` is colored green for visibility.
"""
function _build_secondary_pairs(e::CTException)
    pairs = _Field[]
    hasfield(typeof(e), :context) &&
        !isnothing(e.context) &&
        push!(pairs, ("Context", _lines(e.context), :default))
    hasfield(typeof(e), :suggestion) &&
        !isnothing(e.suggestion) &&
        push!(pairs, ("Hint", _lines(e.suggestion), :green))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Build secondary field `(label, lines, color)` tuples for `ExtensionError` display.

# Arguments
- `e::ExtensionError`: The exception instance.

# Returns
- `Vector{CTBase.Exceptions._Field}`: Vector of `(label, lines, color)` tuples.
  The `Hint` is dynamically generated from `weakdeps`.

# Notes
- The `Hint` field is generated as "Run: using " followed by the joined dependency names.
- This override is necessary because `ExtensionError` does not have a `suggestion` field.
"""
function _build_secondary_pairs(e::ExtensionError)
    pairs = _Field[]
    !isnothing(e.context) && push!(pairs, ("Context", _lines(e.context), :default))
    push!(pairs, ("Hint", _lines("Run: using " * _join_symbols(e.weakdeps)), :green))
    return pairs
end

"""
$(TYPEDSIGNATURES)

Print a pipe-formatted field with dynamic label alignment.

# Arguments
- `io::IO`: Output stream.
- `field::CTBase.Exceptions._Field`: The label, the lines and the colour of the field.
- `max_len::Int`: The maximum label length for alignment.

# Notes
- The first line includes the label, subsequent lines are indented.
- The pipe character `│` is dimmed for visual hierarchy.
"""
function _print_pipe_field(io::IO, field::_Field, max_len::Int)
    label, lines, color = field
    for (i, line) in enumerate(lines)
        # continuation lines keep the │ prefix
        start = i == 1 ? Core._bold(rpad(label, max_len), io) : " "^max_len
        print(io, Core._dim("│", io), "  ", start, "  ")
        _print_colored(io, line, color)
        println(io)
    end
    return nothing
end

"""
$(TYPEDSIGNATURES)

Print colored text based on a color symbol.

# Arguments
- `io::IO`: Output stream.
- `text::AbstractString`: The text to print.
- `color::Symbol`: The color symbol (`:yellow`, `:green`, or any other for default).

# Notes
- `:yellow` and `:green` apply ANSI styling; all other colors print as plain text.
"""
function _print_colored(io, text, color::Symbol)
    if color == :yellow
        print(io, Core._yellow(text, io))  # warning role
    elseif color == :green
        print(io, Core._green(text, io))   # success role
    else
        print(io, text)
    end
end

"""
$(TYPEDSIGNATURES)

Print the first line of the display of an exception: its type and, when it is being
handled, where it was thrown (`TypeName → func, file:line`).

# Arguments
- `io::IO`: Output stream.
- `e::CTException`: The exception to display.
"""
function _print_header(io::IO, e::CTException)
    print(io, Core._red(string(nameof(typeof(e))), io))
    user_frames = _extract_user_frames(_caught_stacktrace())
    if !isempty(user_frames)
        frame = user_frames[1]
        func_name = string(frame.func)
        file_name = basename(string(frame.file))
        print(io, " ", Core._dim("→", io), " ", Core._bold(func_name, io), ", ")
        print(io, Core._yellow("$(file_name):$(frame.line)", io))
    end
    println(io)
    return nothing
end

"""
$(TYPEDSIGNATURES)

Print the body of the display of an exception: its message and its fields. It does not look
up the stack trace.

# Arguments
- `io::IO`: Output stream.
- `e::CTException`: The exception to display.
"""
function _print_body(io::IO, e::CTException)
    # Blank pipe separator
    println(io, Core._dim("│", io))

    # Message (each line gets its own │ prefix)
    for line in split(rstrip(e.msg), '\n')
        println(io, Core._dim("│", io), "  ", Core._bold(line, io))
    end

    primary_pairs = _build_primary_pairs(e)
    secondary_pairs = _build_secondary_pairs(e)

    if !isempty(primary_pairs) || !isempty(secondary_pairs)
        # Global max_len for alignment
        max_len = 0
        for pairs in (primary_pairs, secondary_pairs), field in pairs
            max_len = max(max_len, length(field[1]))
        end

        # Blank pipe separator
        println(io, Core._dim("│", io))

        # Primary fields
        for field in primary_pairs
            _print_pipe_field(io, field, max_len)
        end

        # Separator between primary and secondary
        if !isempty(primary_pairs) && !isempty(secondary_pairs)
            println(io, Core._dim("│", io))
        end

        # Secondary fields
        for field in secondary_pairs
            _print_pipe_field(io, field, max_len)
        end
    end

    # Closing visual
    return println(io, Core._dim("└─", io))
end

"""
$(TYPEDSIGNATURES)

Display an error in a user-friendly format with clear sections and user code location.

# Arguments
- `io::IO`: Output stream
- `e::CTException`: The exception to display
"""
function _format_user_friendly_error(io::IO, e::CTException)
    _print_header(io, e)
    return _print_body(io, e)
end

"""
    Base.showerror(io::IO, e::IncorrectArgument)

Custom error display for IncorrectArgument.
Shows user-friendly format with enriched information.
"""
function Base.showerror(io::IO, e::IncorrectArgument)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::PreconditionError)

Custom error display for PreconditionError.
"""
function Base.showerror(io::IO, e::PreconditionError)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::NotImplemented)

Custom error display for NotImplemented.
"""
function Base.showerror(io::IO, e::NotImplemented)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::ParsingError)

Custom error display for ParsingError.
"""
function Base.showerror(io::IO, e::ParsingError)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::AmbiguousDescription)

Custom error display for AmbiguousDescription.
"""
function Base.showerror(io::IO, e::AmbiguousDescription)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::ExtensionError)

Custom error display for ExtensionError.
"""
function Base.showerror(io::IO, e::ExtensionError)
    return _format_user_friendly_error(io, e)
end

"""
    Base.showerror(io::IO, e::SolverFailure)

Custom error display for SolverFailure.
"""
function Base.showerror(io::IO, e::SolverFailure)
    return _format_user_friendly_error(io, e)
end

"""
    Base.show(io::IO, issue::Issue)

Show an issue as Julia does by default, as a call of its constructor with the values of its
fields. Written out because `juliac --trim` cannot compile the default method.
"""
function Base.show(io::IO, issue::Issue)
    # the name of the type is short in a compact display, and where it is visible
    from = get(io, :module, Main)
    short =
        get(io, :compact, false) === true ||
        (from isa Module && Base.isvisible(:Issue, @__MODULE__, from))
    print(io, short ? "Issue(" : "CTBase.Exceptions.Issue(")
    show(io, issue.msg)
    for text in (issue.suggestion, issue.context)
        print(io, ", ")
        text === nothing ? print(io, "nothing") : show(io, text)
    end
    print(io, ")")
    return nothing
end
