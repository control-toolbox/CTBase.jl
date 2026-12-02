"""
$(TYPEDSIGNATURES)

Configure the documentation build progress report. Call it before `makedocs`.

# Keyword Arguments

- `enabled::Bool`: global switch (default: `true`)
- `io`: output stream, `nothing` for `stderr` (default: `nothing`)
- `show_page_lines::Bool`: one line when a page starts and one when it ends (default: `true`)
- `pareto_levels`: shares of the total time for which the number of pages is reported (default: `(0.5, 0.8, 0.9)`)
- `critical_share::Real`: share of the total time that the listed critical pages account for (default: `0.5`)
- `max_critical::Int`: maximum number of critical pages listed before `+n` (default: `12`)
- `flat_threshold::Real`: fraction of the pages above which the distribution is called flat (default: `0.25`)
- `light_threshold::Real`: finite duration in seconds under which a page counts as light (default: `2.0`)
- `show_compile::Bool`: report the share of compilation (default: `true`)
- `show_sections::Bool`: report the time per section (default: `false`)
- `tsv_path`: file receiving one line per page, or `nothing`; a relative path is resolved against the current directory when this function is called (default: `nothing`)

# Throws

- `CTBase.Exceptions.IncorrectArgument`: If an option is unknown, has the wrong type or an invalid value.

See also: [`CTBase.DevTools.track_documentation_build`](@extref)
"""
function DevTools.track_documentation_build(
    ::DevTools.DocumenterProgressTag; kwargs...
)
    CONFIG[] = _build_config(NamedTuple(kwargs))
    return nothing
end
