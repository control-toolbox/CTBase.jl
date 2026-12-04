"""
The mean is called "skewed" when it is at least this many times the median.
"""
const _SKEW_RATIO = 2.0

"""
$(TYPEDEF)

Statistics of the page times of a build.

# Fields
- `n::Int`: number of pages.
- `elapsed::Float64`: wall time of the expansion.
- `total::Float64`: sum of the page times.
- `median::Float64`: median page time.
- `mean::Float64`: mean page time.
- `skewed::Bool`: the mean is at least `_SKEW_RATIO` times the median.
- `levels::Vector{Tuple{Float64,Int}}`: for each level, the number of pages that reach that share of the time.
- `critical::Vector{_PageRecord}`: the slowest pages reaching `critical_share`, capped at `max_critical`.
- `critical_count::Int`: size of the whole critical set, before the cap.
- `flat::Bool`: the critical set holds at least two pages and more than `flat_threshold` of them.
- `compile_share::Float64`: share of the time spent compiling.
- `light_count::Int`: number of pages under `light_threshold`.
- `light_share::Float64`: share of the time those pages account for.
- `sections::Vector{Pair{String,Float64}}`: time per section, slowest first.
"""
struct _Summary
    n::Int
    elapsed::Float64
    total::Float64
    median::Float64
    mean::Float64
    skewed::Bool
    levels::Vector{Tuple{Float64,Int}}
    critical::Vector{_PageRecord}
    critical_count::Int
    flat::Bool
    compile_share::Float64
    light_count::Int
    light_share::Float64
    sections::Vector{Pair{String,Float64}}
end

"""
$(TYPEDSIGNATURES)

Median of a list of numbers, `0.0` for an empty list.

# Arguments
- `v::AbstractVector{<:Real}`: the values.

# Returns
- `Float64`: the median.
"""
function _median(v::AbstractVector{<:Real})
    isempty(v) && return 0.0
    s = sort(v)
    n = length(s)
    return isodd(n) ? float(s[(n + 1) ÷ 2]) : (s[n ÷ 2] + s[n ÷ 2 + 1]) / 2
end

"""
$(TYPEDSIGNATURES)

Smallest number of pages, taken from the slowest, whose time reaches `share` of the total.

# Arguments
- `sorted_seconds::AbstractVector{<:Real}`: page times, slowest first.
- `share::Real`: the share of the total time, in ]0, 1].

# Returns
- `Int`: the number of pages, `0` if the total time is zero.
"""
function _pages_for_share(sorted_seconds::AbstractVector{<:Real}, share::Real)
    total = sum(sorted_seconds)
    total <= 0 && return 0
    target = share * total * (1 - 1e-12)
    acc = 0.0
    for (i, s) in enumerate(sorted_seconds)
        acc += s
        acc >= target && return i
    end
    return length(sorted_seconds)
end

"""
$(TYPEDSIGNATURES)

Section of a page: its first path component, or `"(root)"` for a page at the root.

# Arguments
- `name::AbstractString`: path of the page, relative to the source directory.

# Returns
- `String`: the section.
"""
function _section(name::AbstractString)
    i = findfirst(c -> c == '/' || c == '\\', name)
    return i === nothing ? "(root)" : String(name[1:(i - 1)])
end

"""
$(TYPEDSIGNATURES)

Compute the statistics of the page times. No assumption is made on their distribution.

# Arguments
- `records::Vector{_PageRecord}`: the finished pages.
- `cfg::_Config`: thresholds of the report.
- `elapsed::Real`: wall time of the expansion.

# Returns
- `_Summary`: the statistics.
"""
function _summarize(records::Vector{_PageRecord}, cfg::_Config, elapsed::Real)
    n = length(records)
    ordered = sort(records; by=r -> (-r.seconds, r.name))
    seconds = [r.seconds for r in ordered]
    total = sum(seconds; init=0.0)
    med = _median(seconds)
    mean_ = n == 0 ? 0.0 : total / n
    levels = [(l, _pages_for_share(seconds, l)) for l in cfg.pareto_levels]
    k = _pages_for_share(seconds, cfg.critical_share)
    critical = ordered[1:min(k, cfg.max_critical)]
    compile = sum(r -> min(r.compile_seconds, r.seconds), records; init=0.0)
    light = filter(r -> r.seconds < cfg.light_threshold, records)
    by_section = Dict{String,Float64}()
    for r in records
        by_section[_section(r.name)] = get(by_section, _section(r.name), 0.0) + r.seconds
    end
    sections = sort!(collect(by_section); by=p -> (-p.second, p.first))
    return _Summary(
        n,
        elapsed,
        total,
        med,
        mean_,
        med > 0 && mean_ >= _SKEW_RATIO * med,
        levels,
        critical,
        k,
        # A single critical page dominates, whatever the number of pages: with few pages,
        # `k / n` alone would call 99 s + 1 s flat.
        k >= 2 && k / n > cfg.flat_threshold,
        total > 0 ? compile / total : 0.0,
        length(light),
        total > 0 ? sum(r -> r.seconds, light; init=0.0) / total : 0.0,
        sections,
    )
end

"""
$(TYPEDSIGNATURES)

Format a fraction as a percentage.

# Arguments
- `x::Real`: the fraction.
- `digits::Int`: number of decimals (default: `0`).

# Returns
- `String`: for instance `"62%"` or `"4.6%"`.
"""
function _pct(x::Real; digits::Int=0)
    v = round(100 * x; digits=digits)
    return string(digits == 0 ? Int(v) : v, "%")
end

"""
$(TYPEDSIGNATURES)

Count of pages with the right plural.

# Arguments
- `n::Integer`: the count.

# Returns
- `String`: `"1 page"` or `"n pages"`.
"""
_pages(n::Integer) = n == 1 ? "1 page" : string(n, " pages")

"""
$(TYPEDSIGNATURES)

Turn the statistics into the lines of the final report.

# Arguments
- `s::_Summary`: the statistics.
- `cfg::_Config`: which parts to show.

# Returns
- `Tuple{String,Vector{String}}`: the headline, and the detail lines (empty when there is nothing to analyse).
"""
function _render(s::_Summary, cfg::_Config)
    head = string(
        _pages(s.n),
        " in ",
        _fmt_duration(s.elapsed),
        if s.n == 0
            ""
        else
            string(
                " — median ",
                _fmt_duration(s.median),
                ", mean ",
                _fmt_duration(s.mean),
                s.skewed ? " (skewed)" : "",
            )
        end,
    )
    lines = String[]
    (s.n == 0 || s.total <= 0) && return head, lines

    parts = [
        string(
            _pct(l), i == 1 ? " of the time" : "", " in $(_pages(k)) ($(_pct(k / s.n)))"
        ) for (i, (l, k)) in enumerate(s.levels)
    ]
    push!(lines, "concentration: " * join(parts, ", "))

    crit = map(s.critical) do r
        share = r.seconds > 0 ? min(r.compile_seconds, r.seconds) / r.seconds : 0.0
        c = cfg.show_compile ? string(" (", _pct(share), " compile)") : ""
        return string(r.name, " ", _fmt_duration(r.seconds), c)
    end
    hidden = s.critical_count - length(s.critical)
    push!(
        lines,
        string(
            "critical ($(_pct(cfg.critical_share)) of the time, $(_pages(s.critical_count))): ",
            join(crit, ", "),
            hidden > 0 ? string(" … +", hidden) : "",
        ),
    )
    s.n >= 2 && push!(
        lines,
        if s.flat
            "distribution: flat, no dominant page"
        else
            "distribution: concentrated in a few pages"
        end,
    )
    cfg.show_compile && push!(lines, "compile: $(_pct(s.compile_share)) of the total time")
    push!(
        lines,
        "light: $(_pages(s.light_count)) under $(_fmt_duration(cfg.light_threshold)) = $(_pct(s.light_share; digits=1)) of the time",
    )
    cfg.show_sections && push!(
        lines,
        "sections: " * join(
            (
                "$(name) $(_fmt_duration(t)) ($(_pct(t / s.total)))" for
                (name, t) in s.sections
            ),
            ", ",
        ),
    )
    return head, lines
end

"""
$(TYPEDSIGNATURES)

Write one line per page, in expansion order, to a tab-separated file.

# Arguments
- `path::AbstractString`: the file; its directory is created if needed.
- `records::Vector{_PageRecord}`: the finished pages.

# Returns
- `AbstractString`: `path`.
"""
function _write_tsv(path::AbstractString, records::Vector{_PageRecord})
    mkpath(dirname(abspath(path)))
    open(path, "w") do io
        println(io, "page\tseconds\tcompile_seconds\tdraft")
        for r in records
            println(
                io,
                r.name,
                '\t',
                round(r.seconds; digits=3),
                '\t',
                round(r.compile_seconds; digits=3),
                '\t',
                r.draft,
            )
        end
    end
    return path
end
