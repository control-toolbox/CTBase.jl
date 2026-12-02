# The mean is called "skewed" when it is at least this many times the median.
const _SKEW_RATIO = 2.0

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

function _median(v::AbstractVector{<:Real})
    isempty(v) && return 0.0
    s = sort(v)
    n = length(s)
    return isodd(n) ? float(s[(n + 1) ÷ 2]) : (s[n ÷ 2] + s[n ÷ 2 + 1]) / 2
end

# Smallest number of pages, taken from the slowest, whose time reaches `share` of the total.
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

function _section(name::AbstractString)
    i = findfirst(c -> c == '/' || c == '\\', name)
    return i === nothing ? "(root)" : String(name[1:(i - 1)])
end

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
        n > 0 && k / n > cfg.flat_threshold,
        total > 0 ? compile / total : 0.0,
        length(light),
        total > 0 ? sum(r -> r.seconds, light; init=0.0) / total : 0.0,
        sections,
    )
end

function _pct(x::Real; digits::Int=0)
    v = round(100 * x; digits=digits)
    return string(digits == 0 ? Int(v) : v, "%")
end

_pages(n::Integer) = n == 1 ? "1 page" : string(n, " pages")

function _render(s::_Summary, cfg::_Config)
    head = string(
        _pages(s.n),
        " in ",
        _fmt_duration(s.elapsed),
        s.n == 0 ? "" : string(
            " — median ",
            _fmt_duration(s.median),
            ", mean ",
            _fmt_duration(s.mean),
            s.skewed ? " (skewed)" : "",
        ),
    )
    lines = String[]
    (s.n == 0 || s.total <= 0) && return head, lines

    parts = [
        string(_pct(l), i == 1 ? " of the time" : "", " in $(_pages(k)) ($(_pct(k / s.n)))")
        for (i, (l, k)) in enumerate(s.levels)
    ]
    push!(lines, "concentration: " * join(parts, ", "))

    crit = map(s.critical) do r
        share = r.seconds > 0 ? min(r.compile_seconds, r.seconds) / r.seconds : 0.0
        c = cfg.show_compile ? string(" (", _pct(share), " compile)") : ""
        string(r.name, " ", _fmt_duration(r.seconds), c)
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
    push!(
        lines,
        s.flat ? "distribution: flat, no dominant page" : "distribution: concentrated in a few pages",
    )
    cfg.show_compile && push!(lines, "compile: $(_pct(s.compile_share)) of the total time")
    push!(
        lines,
        "light: $(_pages(s.light_count)) under $(_fmt_duration(cfg.light_threshold)) = $(_pct(s.light_share; digits=1)) of the time",
    )
    cfg.show_sections && push!(
        lines,
        "sections: " * join(
            ("$(name) $(_fmt_duration(t)) ($(_pct(t / s.total)))" for (name, t) in s.sections),
            ", ",
        ),
    )
    return head, lines
end

function _write_tsv(path::AbstractString, records::Vector{_PageRecord})
    mkpath(dirname(abspath(path)))
    open(path, "w") do io
        println(io, "page\tseconds\tcompile_seconds\tdraft")
        for r in records
            println(
                io,
                r.name, '\t', round(r.seconds; digits=3), '\t', round(r.compile_seconds; digits=3), '\t', r.draft,
            )
        end
    end
    return path
end
