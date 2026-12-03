"""
$(TYPEDEF)

What the tracker measured for one page.

# Fields
- `name::String`: path of the page, relative to the source directory.
- `seconds::Float64`: wall time of the page expansion.
- `compile_seconds::Float64`: compilation time during the page, summed over threads.
- `draft::Bool`: whether the page was built in draft mode.
"""
struct _PageRecord
    name::String
    seconds::Float64
    compile_seconds::Float64
    draft::Bool
end

"""
$(TYPEDEF)

State of a build followed by the tracker.

# Fields
- `config::_Config`: configuration of the run.
- `total::Int`: number of pages of the build.
- `page::Union{Nothing,Documenter.Page}`: page being expanded.
- `name::String`: name of that page.
- `index::Int`: number of pages started so far.
- `t_page::Float64`: start time of the current page.
- `c_page::UInt64`: compile counter (ns) at the start of the current page.
- `t_start::Float64`: start time of the expansion.
- `records::Vector{_PageRecord}`: finished pages, in expansion order.
"""
mutable struct _Run
    config::_Config
    total::Int
    page::Union{Nothing,Documenter.Page}
    name::String
    index::Int
    t_page::Float64
    c_page::UInt64
    t_start::Float64
    records::Vector{_PageRecord}
end

"""
State of the build in progress, and of the last finished one (kept for inspection).
"""
const RUN = Ref{Union{Nothing,_Run}}(nothing)

"""
$(TYPEDSIGNATURES)

Tell whether the tracker is armed and enabled.

# Returns
- `Bool`: `true` if `track_documentation_build` was called with `enabled=true`.
"""
_active() = (c=CONFIG[]; c !== nothing && c.enabled)

"""
$(TYPEDSIGNATURES)

Cumulative compilation time of the process, in nanoseconds.

# Returns
- `UInt64`: compilation time, recompilation included.
"""
_compile_ns() = first(Base.cumulative_compile_time_ns())

"""
$(TYPEDSIGNATURES)

Output stream of a run: the configured one, or `stderr`.

# Arguments
- `run::_Run`: the run.

# Returns
- `IO`: the stream to print to.
"""
_io(run::_Run) = something(run.config.io, stderr)

"""
$(TYPEDSIGNATURES)

Format a duration in seconds: `"35.2 s"` below one minute, `"2 min 25 s"` above.

# Arguments
- `s::Real`: the duration in seconds.

# Returns
- `String`: the formatted duration.
"""
function _fmt_duration(s::Real)
    r = round(s; digits=1)
    # Compare the rounded value, so that 59.97 s reads "1 min 0 s", not "60.0 s".
    r < 60 && return string(r, " s")
    m, r = divrem(round(Int, s), 60)
    return string(m, " min ", r, " s")
end

"""
$(TYPEDSIGNATURES)

Print a line made of a coloured mark followed by plain text, and flush the stream.

The flush matters: Julia buffers `stderr` when it is redirected to a file or a pipe, as on a
CI runner, and an unflushed line would only appear when the buffer fills or the build ends.

# Arguments
- `run::_Run`: the run, which gives the output stream.
- `color::Symbol`: colour of the mark.
- `mark::AbstractString`: the mark (`"→"`, `"✓"`, `"──"`).
- `rest::AbstractString`: the text after the mark.

# Returns
- `Nothing`.
"""
function _say(run::_Run, color::Symbol, mark::AbstractString, rest::AbstractString)
    io = _io(run)
    printstyled(io, mark; color=color, bold=true)
    println(io, rest)
    flush(io)
    return nothing
end

"""
$(TYPEDSIGNATURES)

The `[k/N]` counter of the current page, padded to the width of `N`.

# Arguments
- `run::_Run`: the run.

# Returns
- `String`: for instance `"[ 7/58]"`.
"""
_counter(run::_Run) = string("[", lpad(run.index, ndigits(run.total)), "/", run.total, "]")

"""
$(TYPEDSIGNATURES)

Start following `page`: record its start time and compile counter, and print its `→` line.

# Arguments
- `run::_Run`: the run, updated.
- `doc::Documenter.Document`: the document being built, which gives the page name.
- `page::Documenter.Page`: the page that starts.

# Returns
- `Nothing`.
"""
function _begin_page!(run::_Run, doc::Documenter.Document, page::Documenter.Page)
    run.index += 1
    run.page = page
    run.name = first(k for (k, p) in doc.blueprint.pages if p === page)
    run.t_page = time()
    run.c_page = _compile_ns()
    run.config.show_page_lines && _say(run, :cyan, "  →", " $(_counter(run)) $(run.name)")
    return nothing
end

"""
$(TYPEDSIGNATURES)

Finish the current page, if any: store its record and print its `✓` line.

# Arguments
- `run::_Run`: the run, updated.
- `doc::Documenter.Document`: the document being built, which gives the draft status.

# Returns
- `Nothing`.
"""
function _end_page!(run::_Run, doc::Documenter.Document)
    run.page === nothing && return nothing
    seconds = time() - run.t_page
    compile = (_compile_ns() - run.c_page) / 1e9
    draft = Documenter.is_draft(doc, run.page)
    push!(run.records, _PageRecord(run.name, seconds, compile, draft))
    if run.config.show_page_lines
        tag = draft ? "  [draft]" : ""
        _say(
            run,
            :green,
            "  ✓",
            " $(_counter(run)) $(run.name)  $(_fmt_duration(seconds))$(tag)",
        )
    end
    run.page = nothing
    return nothing
end

"""
$(TYPEDEF)

Pipeline stage run just before `ExpandTemplates`: announces the build and starts the
compile timing. With `doctest = :only`, no page is expanded: it only clears the previous run,
so that `ProgressEnd` stays silent.

See also: [`CTBase.DevTools.track_documentation_build`](@extref)
"""
abstract type ProgressStart <: Documenter.Builder.DocumentPipeline end
"""
$(TYPEDEF)

Expander that matches every node and, at the first node of a page, closes the previous
page and opens the next one. It never stops the other expanders.

See also: [`CTBase.DevTools.track_documentation_build`](@extref)
"""
abstract type PageTracker <: Documenter.Expanders.ExpanderPipeline end
"""
$(TYPEDEF)

Pipeline stage run just after `ExpandTemplates`: closes the last page, stops the compile
timing, prints the report and writes the TSV file.

See also: [`CTBase.DevTools.track_documentation_build`](@extref)
"""
abstract type ProgressEnd <: Documenter.Builder.DocumentPipeline end

# Run just before / after `ExpandTemplates` (order 2.0); the tracker runs before every
# other expander of a node and never stops the others (`strict` is false).
Documenter.Selectors.order(::Type{ProgressStart}) = 1.95
Documenter.Selectors.order(::Type{ProgressEnd}) = 2.05
Documenter.Selectors.order(::Type{PageTracker}) = 0.0
Documenter.Selectors.matcher(::Type{PageTracker}, node, page, doc) = true
Documenter.Selectors.strict(::Type{PageTracker}) = false
function Documenter.Selectors.disable(
    ::Type{T}
) where {T<:Union{ProgressStart,PageTracker,ProgressEnd}}
    return !_active()
end

function Documenter.Selectors.runner(::Type{ProgressStart}, doc::Documenter.Document)
    if doc.user.doctest === :only
        RUN[] = nothing
        return nothing
    end
    run = _Run(
        CONFIG[], length(doc.blueprint.pages), nothing, "", 0, 0.0, 0, time(), _PageRecord[]
    )
    RUN[] = run
    Base.cumulative_compile_timing(true)
    mode = Documenter.is_draft(doc) ? "on" : "off"
    _say(
        run,
        :blue,
        "──",
        " DocumenterProgress: $(run.total) pages, global draft mode: $(mode)",
    )
    return nothing
end

function Documenter.Selectors.runner(
    ::Type{PageTracker}, node, page::Documenter.Page, doc::Documenter.Document
)
    run = RUN[]
    (run === nothing || page === run.page) && return nothing
    _end_page!(run, doc)
    _begin_page!(run, doc, page)
    return nothing
end

function Documenter.Selectors.runner(::Type{ProgressEnd}, doc::Documenter.Document)
    run = RUN[]
    run === nothing && return nothing
    _end_page!(run, doc)
    Base.cumulative_compile_timing(false)
    summary = _summarize(run.records, run.config, time() - run.t_start)
    head, lines = _render(summary, run.config)
    _say(run, :blue, "──", " " * head)
    foreach(l -> println(_io(run), "   ", l), lines)
    path = run.config.tsv_path
    if path !== nothing
        _write_tsv(path, run.records)
        println(_io(run), "   page times written to ", path)
    end
    flush(_io(run))
    return nothing
end
