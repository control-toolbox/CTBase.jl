struct _PageRecord
    name::String
    seconds::Float64
    compile_seconds::Float64
    draft::Bool
end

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

# State of the build in progress, and of the last finished one (kept for inspection).
const RUN = Ref{Union{Nothing,_Run}}(nothing)

_active() = (c = CONFIG[]; c !== nothing && c.enabled)

_compile_ns() = first(Base.cumulative_compile_time_ns())

_io(run::_Run) = something(run.config.io, stderr)

function _fmt_duration(s::Real)
    s < 60 && return string(round(s; digits=1), " s")
    m, r = divrem(round(Int, s), 60)
    return string(m, " min ", r, " s")
end

function _say(run::_Run, color::Symbol, mark::AbstractString, rest::AbstractString)
    io = _io(run)
    printstyled(io, mark; color=color, bold=true)
    println(io, rest)
    return nothing
end

_counter(run::_Run) = string("[", lpad(run.index, ndigits(run.total)), "/", run.total, "]")

function _begin_page!(run::_Run, doc::Documenter.Document, page::Documenter.Page)
    run.index += 1
    run.page = page
    run.name = first(k for (k, p) in doc.blueprint.pages if p === page)
    run.t_page = time()
    run.c_page = _compile_ns()
    run.config.show_page_lines && _say(run, :cyan, "  →", " $(_counter(run)) $(run.name)")
    return nothing
end

function _end_page!(run::_Run, doc::Documenter.Document)
    run.page === nothing && return nothing
    seconds = time() - run.t_page
    compile = (_compile_ns() - run.c_page) / 1e9
    draft = Documenter.is_draft(doc, run.page)
    push!(run.records, _PageRecord(run.name, seconds, compile, draft))
    if run.config.show_page_lines
        tag = draft ? "  [draft]" : ""
        _say(run, :green, "  ✓", " $(_counter(run)) $(run.name)  $(_fmt_duration(seconds))$(tag)")
    end
    run.page = nothing
    return nothing
end

abstract type ProgressStart <: Documenter.Builder.DocumentPipeline end
abstract type PageTracker <: Documenter.Expanders.ExpanderPipeline end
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
    run = _Run(
        CONFIG[], length(doc.blueprint.pages), nothing, "", 0, 0.0, 0, time(), _PageRecord[]
    )
    RUN[] = run
    Base.cumulative_compile_timing(true)
    mode = Documenter.is_draft(doc) ? "on" : "off"
    _say(run, :blue, "──", " DocumenterProgress: $(run.total) pages, global draft mode: $(mode)")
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
    return nothing
end
