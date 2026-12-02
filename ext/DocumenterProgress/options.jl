const _CALLER = "track_documentation_build"

function _require(cond::Bool, name::Symbol, got, expected::AbstractString)
    cond || throw(
        Exceptions.IncorrectArgument(
            "invalid value for option `$(name)`";
            got=repr(got),
            expected=expected,
            context=_CALLER,
        ),
    )
    return true
end

_is_share(x) = x isa Real && 0 < x <= 1

function _check_levels(x)
    ok =
        !isempty(x) &&
        all(_is_share, x) &&
        all(i -> x[i] < x[i + 1], firstindex(x):(lastindex(x) - 1))
    return _require(ok, :pareto_levels, x, "a non-empty, strictly increasing list in ]0, 1]")
end

# `io` defaults to `nothing` and is resolved to `stderr` when printing: a `stderr` stored
# here would be the stream of the precompilation process, not of the build.
const _OPTIONS = (
    enabled=Options.OptionDefinition(;
        name=:enabled,
        type=Bool,
        default=true,
        description="Global switch: when false, the build is left untouched",
    ),
    io=Options.OptionDefinition(;
        name=:io,
        type=Union{Nothing,IO},
        default=nothing,
        description="Output stream of the report (`nothing` means `stderr`)",
    ),
    show_page_lines=Options.OptionDefinition(;
        name=:show_page_lines,
        type=Bool,
        default=true,
        description="Print one line when a page starts and one when it ends",
    ),
    pareto_levels=Options.OptionDefinition(;
        name=:pareto_levels,
        type=Union{Tuple,AbstractVector},
        default=(0.5, 0.8, 0.9),
        description="Shares of the total time for which the number of pages is reported",
        validator=_check_levels,
    ),
    critical_share=Options.OptionDefinition(;
        name=:critical_share,
        type=Real,
        default=0.5,
        description="Share of the total time that the listed critical pages account for",
        validator=x -> _require(_is_share(x), :critical_share, x, "a number in ]0, 1]"),
    ),
    max_critical=Options.OptionDefinition(;
        name=:max_critical,
        type=Int,
        default=12,
        description="Maximum number of critical pages listed before `+n`",
        validator=x -> _require(x >= 1, :max_critical, x, "an integer >= 1"),
    ),
    flat_threshold=Options.OptionDefinition(;
        name=:flat_threshold,
        type=Real,
        default=0.25,
        description="Fraction of the pages above which the time distribution is called flat",
        validator=x -> _require(_is_share(x), :flat_threshold, x, "a number in ]0, 1]"),
    ),
    light_threshold=Options.OptionDefinition(;
        name=:light_threshold,
        type=Real,
        default=2.0,
        description="Duration in seconds under which a page counts as light",
        validator=x -> _require(x >= 0, :light_threshold, x, "a number >= 0"),
    ),
    show_compile=Options.OptionDefinition(;
        name=:show_compile,
        type=Bool,
        default=true,
        description="Report the share of the time spent compiling, per page and overall",
    ),
    show_sections=Options.OptionDefinition(;
        name=:show_sections,
        type=Bool,
        default=false,
        description="Report the time per section (first directory of the page path)",
    ),
    tsv_path=Options.OptionDefinition(;
        name=:tsv_path,
        type=Union{Nothing,AbstractString},
        default=nothing,
        description="Write one line per page (page, seconds, compile seconds, draft) to this file",
    ),
)

struct _Config
    enabled::Bool
    io::Union{Nothing,IO}
    show_page_lines::Bool
    pareto_levels::Vector{Float64}
    critical_share::Float64
    max_critical::Int
    flat_threshold::Float64
    light_threshold::Float64
    show_compile::Bool
    show_sections::Bool
    tsv_path::Union{Nothing,String}
end

const CONFIG = Ref{Union{Nothing,_Config}}(nothing)

function reset_config!()
    CONFIG[] = nothing
    return nothing
end

function _build_config(kwargs::NamedTuple)
    opts, rest = Options.extract_options(kwargs, _OPTIONS)
    isempty(rest) || throw(
        Exceptions.IncorrectArgument(
            "unknown option";
            got=join(string.(keys(rest)), ", "),
            expected=join(string.(keys(_OPTIONS)), ", "),
            context=_CALLER,
        ),
    )
    v(name) = opts[name].value
    tsv = v(:tsv_path)
    return _Config(
        v(:enabled),
        v(:io),
        v(:show_page_lines),
        collect(Float64, v(:pareto_levels)),
        Float64(v(:critical_share)),
        v(:max_critical),
        Float64(v(:flat_threshold)),
        Float64(v(:light_threshold)),
        v(:show_compile),
        v(:show_sections),
        isnothing(tsv) ? nothing : String(tsv),
    )
end
