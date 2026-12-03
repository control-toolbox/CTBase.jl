module CTBasePlots

# =============================================================================
# CTBasePlots — the Plots.jl backend for CTBase.Plotting.
#
# It adds methods to `Plotting.render`/`render!` on `PlotsBackend`, turning the
# backend-agnostic IR (weighted tree of Axes) into a laid-out, styled Plots.Plot.
# This is the ONLY place that depends on Plots. It is a generalised port of the
# CTFlows PlotEngine: weighted layout, per-series style, decorations, x per cell.
# =============================================================================

using Plots: Plots
using DocStringExtensions: TYPEDSIGNATURES

using CTBase: Plotting
using CTBase: Exceptions

# --- fonts / margins (semantic sizes come from src; Plots objects made here) --
"""
    _TITLE_FONT

Title font object built from the semantic size `Plotting._TITLE_FONT_SIZE`.
"""
const _TITLE_FONT = Plots.font(Plotting._TITLE_FONT_SIZE, Plots.default(:fontfamily))

"""
    _LABEL_FONT_SIZE

Label font size, forwarded from `Plotting._LABEL_FONT_SIZE`.
"""
const _LABEL_FONT_SIZE = Plotting._LABEL_FONT_SIZE

"""
    _LEFT_MARGIN

Default left margin (5 mm) of a rendered figure, unless the user gives one.
"""
const _LEFT_MARGIN = 5 * Plots.Measures.mm

"""
    _BOTTOM_MARGIN

Default bottom margin (5 mm) of a rendered figure, unless the user gives one.
"""
const _BOTTOM_MARGIN = 5 * Plots.Measures.mm

"""
    _MARGIN_KEYS

The margin attributes of a plot: `margin` sets the four of them, the others one side.
"""
const _MARGIN_KEYS = (:margin, :left_margin, :bottom_margin, :top_margin, :right_margin)

"""
$(TYPEDSIGNATURES)

Map every spelling of a margin attribute (`leftmargin`, `left_margins`, …) to its
canonical name in `_MARGIN_KEYS`.
"""
function _margin_aliases()
    d = Dict{Symbol,Symbol}(k => k for k in _MARGIN_KEYS)
    for k in _MARGIN_KEYS, a in Plots.aliases(k)
        d[a] = k
    end
    return d
end

"""
$(TYPEDSIGNATURES)

Margins of a rendered figure: the defaults of CTBase (`_LEFT_MARGIN`, `_BOTTOM_MARGIN`),
where the user's `axes_user` gives none, and the user's own otherwise. A `margin` of the
user stands for the four sides, so it replaces both defaults.
"""
function _margins(axes_user)
    names = _margin_aliases()
    user = NamedTuple(names[k] => v for (k, v) in pairs(axes_user) if haskey(names, k))
    defaults = if haskey(user, :margin)
        NamedTuple()
    else
        (; left_margin=_LEFT_MARGIN, bottom_margin=_BOTTOM_MARGIN)
    end
    return merge(defaults, user)
end

# --- style translation : neutral vocabulary -> Plots attributes ---------------
"""
$(TYPEDSIGNATURES)

Translate a neutral style `NamedTuple` into Plots-compatible attributes.

`z_order` is dropped (Plots has no z attribute; it drives draw order instead) and
`backend_kwargs` is merged in as the escape hatch for raw Plots options.
"""
function _translate_style(style::NamedTuple)
    bk = get(style, :backend_kwargs, NamedTuple())
    kept = NamedTuple()
    for k in keys(style)
        (k === :backend_kwargs || k === :z_order) && continue
        kept = merge(kept, NamedTuple{(k,)}((style[k],)))
    end
    return merge(kept, bk)
end

"""
$(TYPEDSIGNATURES)

Names under which a keyword is accepted as an attribute of a series: the canonical names
of `Plots.attributes(:Series)` and every alias of Plots (`color` for `seriescolor`, `lw`
for `linewidth`, `ls` for `linestyle`, …).
"""
function _series_keys()
    canonical = Plots.attributes(:Series)
    keys = Set{Symbol}(canonical)
    for k in canonical
        union!(keys, Plots.aliases(k))
    end
    return keys
end

"""
$(TYPEDSIGNATURES)

Split user keyword arguments into series attributes (accepted by `Plots.attributes(:Series)`,
under their canonical name or an alias) and the remaining subplot/plot attributes.

# Returns
- `(series, other)`: two `NamedTuple`s — series attributes and everything else.
"""
function _partition_user(; kwargs...)
    ok = _series_keys()
    series = NamedTuple(kw for kw in kwargs if kw[1] in ok)
    other = NamedTuple(kw for kw in kwargs if !(kw[1] in ok))
    return series, other
end

"""
    _RESERVED_AXES_KEYS

Subplot metadata keys that the renderer sets itself; user overrides of these
(except `legend` and `ylims`, handled explicitly) are ignored to preserve the
computed layout, with a warning. `title`, `xlabel` and `ylabel` are resolved earlier
on the IR by `Plotting._resolve_labels`.
"""
const _RESERVED_AXES_KEYS = (:subplot, :legend, :ylims, :titlefont, :guidefontsize)

# --- ylims resolution ---------------------------------------------------------
"""
$(TYPEDSIGNATURES)

Resolve the y-axis limits for `ax`.

`nothing` is passed through; a tuple is used as-is; `:auto` delegates to Plots;
`:auto_guarded` widens a (near-)constant series so the axis does not collapse.
"""
function _resolve_ylims(ax::Plotting.Axes)
    yl = ax.ylims
    yl === :auto_guarded || return yl
    guarded = Plotting._guard_range(Plotting._data_range(ax)...)
    return guarded === nothing ? :auto : guarded
end

# --- y-limits of an overlaid cell (CTBase.jl#686) -----------------------------

"""
Per plot, the [`CTBase.Plotting.YLimsTrack`](@extref) of each subplot whose y-limits the
renderer resolves itself (and pins as numeric limits): `render!` re-resolves them over the
union of the data. A subplot with `ylims` given by the user is not tracked.
"""
const _TRACKS = WeakKeyDict{Any,Dict{Int,Plotting.YLimsTrack}}()

"""
$(TYPEDSIGNATURES)

Set the y-limits of subplot `sp` of `p` from the track `tr`: pinned when the data are
(near-)constant, otherwise automatic, with room above the data for the annotations.
"""
function _apply_ylims!(p, sp::Int, tr::Plotting.YLimsTrack)
    pinned = Plotting._guarded(tr)
    if pinned !== nothing
        Plots.plot!(p; subplot=sp, ylims=pinned)
        return p
    end
    Plots.plot!(p; subplot=sp, ylims=:auto)
    if tr.headroom
        lo, hi = Plots.ylims(p[sp])
        Plots.plot!(
            p; subplot=sp, ylims=(lo, hi + Plotting._ANNOTATION_HEADROOM * (hi - lo))
        )
    end
    return p
end

# --- drawing one Axes into subplot `sp` of plot `p` ---------------------------

"""
$(TYPEDSIGNATURES)

Map a series attribute name to its canonical name in Plots (`lw` → `linewidth`, `c` and
`color` → `seriescolor`, …); a name that is not a series attribute is returned as is.
"""
function _canonical(k::Symbol)
    if isempty(_CANONICAL)
        for c in Plots.attributes(:Series)
            _CANONICAL[c] = c
            for a in Plots.aliases(c)
                _CANONICAL[a] = c
            end
        end
    end
    return get(_CANONICAL, k, k)
end

"""
    _CANONICAL

Cache of [`_canonical`](@ref): every series attribute name of Plots, canonical or alias,
mapped to its canonical name. Filled on first use.
"""
const _CANONICAL = Dict{Symbol,Symbol}()

"""
$(TYPEDSIGNATURES)

Keyword arguments of `Plots.plot!` for the series `s`: the layers of `s` and the series
keywords `user` resolved by `CTBase.Plotting._series_attributes` under the canonical
names of Plots (so `lw` and `linewidth` are one attribute), `z_order` dropped (it drives
the draw order), `backend_kwargs` last.
"""
function _series_kwargs(s::Plotting.Series, user::NamedTuple)
    attrs, bk = Plotting._series_attributes(s, user; canon=_canonical)
    kept = NamedTuple(p for p in pairs(attrs) if p[1] !== :z_order)
    return merge(kept, bk)
end

"""
$(TYPEDSIGNATURES)

Draw a single [`CTBase.Plotting.Series`](@extref) `s` into subplot `sp` of plot `p`, with the
attributes of [`_series_kwargs`](@ref): the `user` keywords override the defaults of
the series, but not its style.
"""
function _draw_series!(p, s::Plotting.Series, sp::Int; user...)
    Plots.plot!(p, s.x, s.y; subplot=sp, _series_kwargs(s, NamedTuple(user))...)
    return p
end

"""
$(TYPEDSIGNATURES)

Draw a reference line (`HLine` or `VLine`) into subplot `sp` of plot `p`.

The line is a secondary series (`primary=false`): Plots gives the automatic colours to the
primary series, one after the other in each subplot, and a line that took one would shift
the colour of the next curve of that subplot only. With secondary lines, the k-th curve
drawn into a figure has the same colour in every subplot, whatever the lines it holds.
"""
function _draw_decoration!(p, d::Plotting.HLine, sp::Int)
    Plots.hline!(
        p, [d.value]; subplot=sp, label="", primary=false, _translate_style(d.style)...
    )
    return p
end
function _draw_decoration!(p, d::Plotting.VLine, sp::Int)
    Plots.vline!(
        p, [d.value]; subplot=sp, label="", primary=false, _translate_style(d.style)...
    )
    return p
end

"""
$(TYPEDSIGNATURES)

Fallback for a decoration the Plots backend cannot draw (see
[`CTBase.Plotting.AbstractDecoration`](@extref)).

# Throws
- [`CTBase.Exceptions.NotImplemented`](@extref): always.
"""
function _draw_decoration!(p, d::Plotting.AbstractDecoration, sp::Int)
    return throw(
        Exceptions.NotImplemented(
            "the Plots backend cannot draw a $(nameof(typeof(d)))";
            required_method="CTBasePlots._draw_decoration!(p, ::$(nameof(typeof(d))), sp::Int)",
            suggestion="define _draw_decoration! for this decoration in the Plots extension",
            context="Plots rendering of a decoration",
        ),
    )
end

"""
$(TYPEDSIGNATURES)

Translate the neutral text style of an [`CTBase.Plotting.Annotation`](@extref) into a
`Plots.Font`: `fontsize` (default `Plotting._ANNOTATION_FONT_SIZE`), `color` (default `:black`), `halign` (`:left`,
`:center`, `:right`) and `valign` (`:bottom`, `:center`, `:top`), both centred by default.
"""
function _annotation_font(style::NamedTuple)
    h = get(style, :halign, :center)
    v = get(style, :valign, :center)
    return Plots.font(;
        pointsize=get(style, :fontsize, Plotting._ANNOTATION_FONT_SIZE),
        color=get(style, :color, :black),
        halign=(h === :center ? :hcenter : h),
        valign=(v === :center ? :vcenter : v),
    )
end

"""
$(TYPEDSIGNATURES)

Draw an [`CTBase.Plotting.Annotation`](@extref) into subplot `sp` of plot `p`. Its relative
ordinate is converted with the y-range of the subplot, so call it once the series and the
axis limits are set. `backend_kwargs` of the style are forwarded to `Plots.annotate!`.
"""
function _draw_decoration!(p, a::Plotting.Annotation, sp::Int)
    lo, hi = Plots.ylims(p[sp])
    txt = Plots.text(a.text, _annotation_font(a.style))
    bk = get(a.style, :backend_kwargs, NamedTuple())
    Plots.annotate!(p, a.x, lo + a.y * (hi - lo), txt; subplot=sp, bk...)
    return p
end

"""
$(TYPEDSIGNATURES)

Draw all series (in z-order) and decorations of `ax` into subplot `sp` of plot `p`.

`series_user` are forwarded to every series; `axes_user` are subplot attributes
applied to the cell, with `legend`/`ylims` overriding the IR defaults. When
`overlay` is true, only series and decorations are added (axis metadata untouched, except
the y-limits resolved by the renderer, which are refitted to every series).
"""
function _draw_axes!(
    p,
    ax::Plotting.Axes,
    sp::Int;
    overlay::Bool=false,
    series_user=NamedTuple(),
    axes_user=NamedTuple(),
)
    order = sortperm(
        collect(1:length(ax.series));
        by=i -> Plotting._z_rank(Plotting._z_order(ax.series[i])),
    )
    for i in order
        _draw_series!(p, ax.series[i], sp; series_user...)
    end
    for d in ax.decorations
        d isa Plotting.Annotation || _draw_decoration!(p, d, sp)
    end
    if overlay
        # the limits pinned by the first `render` are re-resolved over the union of the data
        tr = get(get(_TRACKS, p, Dict{Int,Plotting.YLimsTrack}()), sp, nothing)
        if tr !== nothing
            Plotting._extend!(tr, ax)
            _apply_ylims!(p, sp, tr)
        end
        return _draw_annotations!(p, ax, sp)
    end
    # user `legend` / `ylims` override the IR defaults; other user subplot attributes
    # (grid, framestyle, …) are applied as-is; reserved metadata keys are protected.
    # The legend shows when the IR asks for it (`:group`) or when a series carries a
    # non-empty label — from the IR or from a user `label=` on an otherwise
    # legend-less `:split` cell.
    _labeled =
        !isempty(get(series_user, :label, "")) || any(s -> !isempty(s.label), ax.series)
    legend_val = get(axes_user, :legend, (ax.legend || _labeled) ? :best : false)
    yl = haskey(axes_user, :ylims) ? axes_user[:ylims] : _resolve_ylims(ax)
    extra = NamedTuple(kw for kw in pairs(axes_user) if !(kw[1] in _RESERVED_AXES_KEYS))
    attrs = (;
        subplot=sp,
        title=ax.title,
        xlabel=ax.xlabel,
        ylabel=ax.ylabel,
        legend=legend_val,
        titlefont=_TITLE_FONT,
        guidefontsize=_LABEL_FONT_SIZE,
    )
    if yl === nothing
        Plots.plot!(p; attrs..., extra...)
    else
        Plots.plot!(p; attrs..., ylims=yl, extra...)
    end
    tr = Plotting._ylims_track(ax; user_ylims=haskey(axes_user, :ylims))
    tr === nothing || (get!(Dict{Int,Plotting.YLimsTrack}, _TRACKS, p)[sp] = tr)
    # automatic y-limits: room above the data for the annotations
    if !(yl isa Tuple) && any(d -> d isa Plotting.Annotation, ax.decorations)
        lo, hi = Plots.ylims(p[sp])
        Plots.plot!(
            p; subplot=sp, ylims=(lo, hi + Plotting._ANNOTATION_HEADROOM * (hi - lo))
        )
    end
    return _draw_annotations!(p, ax, sp)
end

"""
$(TYPEDSIGNATURES)

Draw the [`CTBase.Plotting.Annotation`](@extref)s of `ax` into subplot `sp` of plot `p`, last:
their relative ordinates need the final y-range of the subplot.
"""
function _draw_annotations!(p, ax::Plotting.Axes, sp::Int)
    for d in ax.decorations
        d isa Plotting.Annotation && _draw_decoration!(p, d, sp)
    end
    return p
end

# --- new render : recursive composition of the weighted tree ------------------

"""
$(TYPEDSIGNATURES)

Normalise weights `w` to a `Vector{Float64}` that sums to 1.
"""
_normalized(w) = collect(Float64, w) ./ sum(w)

"""
$(TYPEDSIGNATURES)

Recursively render a layout node into a `Plots.Plot`.

`Leaf` produces a single-axes plot; `VBox`/`HBox` compose child plots with a
weighted grid layout. A single-child box is unwrapped (Plots rejects a lone
height/width of 1.0).
"""
function _render_node(node::Plotting.Leaf; series_user=NamedTuple(), axes_user=NamedTuple())
    p = Plots.plot()
    _draw_axes!(p, node.axes, 1; series_user=series_user, axes_user=axes_user)
    return p
end
# A single-child box carries no geometry of its own: render the child directly
# (Plots.grid rejects a lone height/width of 1.0, and a 1×1 wrapper is useless).
function _render_node(node::Plotting.VBox; series_user=NamedTuple(), axes_user=NamedTuple())
    if length(node.children) == 1
        return _render_node(node.children[1]; series_user=series_user, axes_user=axes_user)
    end
    subs = [
        _render_node(c; series_user=series_user, axes_user=axes_user) for c in node.children
    ]
    return Plots.plot(
        subs...; layout=Plots.grid(length(subs), 1; heights=_normalized(node.weights))
    )
end
function _render_node(node::Plotting.HBox; series_user=NamedTuple(), axes_user=NamedTuple())
    if length(node.children) == 1
        return _render_node(node.children[1]; series_user=series_user, axes_user=axes_user)
    end
    subs = [
        _render_node(c; series_user=series_user, axes_user=axes_user) for c in node.children
    ]
    return Plots.plot(
        subs...; layout=Plots.grid(1, length(subs); widths=_normalized(node.weights))
    )
end

"""
$(TYPEDSIGNATURES)

Render `fig` into a new `Plots.Plot` (Plots backend). Series attributes among
`kwargs` (`color`, `linewidth`, `label`, …) are forwarded to every series; the rest
(`legend`, `grid`, …) are applied to every cell.

Label keywords are resolved on the IR: `xlabel` replaces the x label of the cells
that carry one, `title` replaces the overall figure title, and `ylabel` is ignored
with a warning (each cell has its own y label). The renderer-owned keys `subplot`,
`titlefont` and `guidefontsize` are ignored with a warning.
"""
function Plotting.render(::Plotting.PlotsBackend, fig::Plotting.Figure; kwargs...)
    fig, rest = Plotting._resolve_labels(fig; kwargs...)
    series_user, axes_user = _partition_user(; rest...)
    ignored = [k for k in (:subplot, :titlefont, :guidefontsize) if haskey(axes_user, k)]
    isempty(ignored) || @warn(
        "Keyword(s) $(join(map(k -> "`$k`", ignored), ", ")) are set by the renderer and ignored."
    )
    p = _render_node(fig.root; series_user=series_user, axes_user=axes_user)
    sz = Plotting.default_size(fig)
    root_attrs = (; size=sz, _margins(axes_user)...)
    if fig.title === nothing
        Plots.plot!(p; root_attrs...)
    else
        Plots.plot!(p; root_attrs..., plot_title=fig.title)
    end
    return p
end

"""
$(TYPEDSIGNATURES)

Overlay `fig` onto an existing Plots plot `target`, targeting existing subplots
by the deterministic leaf order. Series/decorations are added; axes untouched, except
the y-limits the renderer resolved itself, which are refitted so that no series is clipped.

The label keywords `title`, `xlabel` and `ylabel` have no effect here, since the axes are
untouched: they are ignored with a warning.
"""
function Plotting.render!(::Plotting.PlotsBackend, target, fig::Plotting.Figure; kwargs...)
    Plotting._warn_overlay_labels(; kwargs...)
    series_user, axes_user = _partition_user(; kwargs...)
    for (i, leaf) in enumerate(Plotting.leaves(fig.root))
        _draw_axes!(
            target, leaf.axes, i; overlay=true, series_user=series_user, axes_user=axes_user
        )
    end
    return target
end

end # module CTBasePlots
