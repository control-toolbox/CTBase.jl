module CTBaseMakie

# =============================================================================
# CTBaseMakie — the Makie.jl backend for CTBase.Plotting.
#
# It adds methods to `Plotting.render`/`render!` on `MakieBackend`, turning the
# backend-agnostic IR (weighted tree of Axes) into a laid-out, styled
# `Makie.Figure`: the weighted `HBox`/`VBox` tree maps onto nested
# `Makie.GridLayout`s with `rowsize!`/`colsize!` set to `Makie.Auto(weight)`.
# This is the ONLY place that depends on Makie. It mirrors the `CTBasePlots`
# backend feature for feature: weighted layout, per-series style, `seriestype`
# dispatch, `z_order` draw ordering, `HLine`/`VLine` decorations, user-kwarg
# partition and `render!` overlay.
# =============================================================================

using Makie: Makie
using DocStringExtensions: TYPEDSIGNATURES

using CTBase: Plotting
using CTBase: Exceptions

# --- style translation : neutral vocabulary -> Makie attributes ---------------

"""
$(TYPEDSIGNATURES)

Translate a neutral colour into one Makie understands: an integer is read as a
palette index (`Makie.Cycled`), anything else (a `Symbol`, a `Colorant`, a string)
is passed through unchanged.
"""
_makie_color(c::Integer) = Makie.Cycled(c)
_makie_color(c) = c

"""
    _STYLE_DROP

Style keys consumed by the renderer itself (not forwarded as plot attributes):
`backend_kwargs` is the raw-Makie escape hatch, `z_order` drives draw order,
`seriestype` selects the plotting function, `label` is set explicitly per series.
"""
const _STYLE_DROP = (:backend_kwargs, :z_order, :seriestype, :label)

"""
$(TYPEDSIGNATURES)

Translate a neutral series/decoration `style` `NamedTuple` into Makie attributes:
keep `color` (via [`_makie_color`](@ref)), `linewidth`, `linestyle`, `alpha`, …;
drop the [`_STYLE_DROP`](@ref) keys; merge `backend_kwargs` last as the escape
hatch for raw Makie options.
"""
function _translate_style(style::NamedTuple)
    kept = NamedTuple()
    for k in keys(style)
        k in _STYLE_DROP && continue
        v = k === :color ? _makie_color(style[k]) : style[k]
        kept = merge(kept, NamedTuple{(k,)}((v,)))
    end
    return merge(kept, get(style, :backend_kwargs, NamedTuple()))
end

"""
    _LINE_ONLY

Attributes of a line that `Makie.scatter!` rejects: dropped from a `:scatter` series.
"""
const _LINE_ONLY = (:linewidth, :linestyle)

"""
    _MARKER_ONLY

Attributes of a marker that `Makie.lines!` and `Makie.stairs!` reject: dropped from a
`:path` or `:steppost` series.
"""
const _MARKER_ONLY = (:marker, :markersize)

# --- user keyword-argument partition -----------------------------------------

"""
    _SERIES_USER_KEYS

User keyword arguments forwarded to every series, below its style (see
[`_draw_one!`](@ref)). `seriestype` picks the plotting function (`lines!` / `stairs!` /
`scatter!`) when the series does not set one in its style.
"""
const _SERIES_USER_KEYS = (
    :color, :linewidth, :linestyle, :alpha, :marker, :markersize, :label, :seriestype
)

"""
    _AXIS_USER_KEYS

User keyword arguments forwarded to every `Makie.Axis` constructor. `legend` and
`ylims` are handled explicitly and are not in this list; any other unknown key is
silently ignored (the Plots backend warns; `Makie.Axis` cannot accept it).
"""
const _AXIS_USER_KEYS = (
    :xscale,
    :yscale,
    :xgridvisible,
    :ygridvisible,
    :xticksvisible,
    :yticksvisible,
    :xticklabelsvisible,
    :yticklabelsvisible,
    :xreversed,
    :yreversed,
    :xautolimitmargin,
    :yautolimitmargin,
    :xticks,
    :yticks,
    :aspect,
)

"""
    _RESERVED_AXES_KEYS

Axis keys the renderer sets itself; `legend` / `ylims` are handled explicitly and
not forwarded to the `Makie.Axis` constructor. `title`, `xlabel` and `ylabel` are
resolved earlier on the IR by `Plotting._resolve_labels`.
"""
const _RESERVED_AXES_KEYS = (:legend, :ylims)

"""
$(TYPEDSIGNATURES)

Split user keyword arguments into `(series_user, axes_user)`: series attributes
([`_SERIES_USER_KEYS`](@ref)) forwarded to every series, and axis attributes
([`_AXIS_USER_KEYS`](@ref) plus `legend` / `ylims`) forwarded to every cell.
Unrecognised keys are dropped.
"""
function _partition_user(; kwargs...)
    series = NamedTuple()
    axs = NamedTuple()
    for (k, v) in kwargs
        if k in _SERIES_USER_KEYS
            series = merge(series, NamedTuple{(k,)}((v,)))
        elseif k === :legend || k === :ylims || k in _AXIS_USER_KEYS
            axs = merge(axs, NamedTuple{(k,)}((v,)))
        end
    end
    return series, axs
end

# --- ylims resolution (ported from CTBasePlots._resolve_ylims) ----------------

"""
$(TYPEDSIGNATURES)

Resolve the y-axis limits for `ax`: `nothing`/`:auto` leave the Makie default;
a tuple is used as-is; `:auto_guarded` widens a (near-)constant series so the
axis does not collapse to a line.

# Returns
- `nothing` when Makie should auto-scale, or a `(lo, hi)` tuple to pin.
"""
function _resolve_ylims(ax::Plotting.Axes)
    yl = ax.ylims
    yl === nothing && return nothing
    yl isa Tuple && return yl
    yl === :auto && return nothing
    # :auto_guarded
    return Plotting._guard_range(Plotting._data_range(ax)...)
end

"""
$(TYPEDSIGNATURES)

Map a Plots-style legend position symbol (`:bottomright`, `:topleft`, …) to the
closest `Makie.axislegend` position; unknown symbols fall back to `:rt`.
"""
function _legend_position(s::Symbol)
    m = (
        topright=:rt,
        topleft=:lt,
        bottomright=:rb,
        bottomleft=:lb,
        top=:ct,
        bottom=:cb,
        left=:lc,
        right=:rc,
        best=:rt,
    )
    return get(m, s, :rt)
end

# --- drawing one series / one decoration -------------------------------------

"""
$(TYPEDSIGNATURES)

Draw one [`CTBase.Plotting.Series`](@extref) into `axis`. Its attributes and the `user`
keywords are resolved by `CTBase.Plotting._series_attributes` (the `user` keywords
override the defaults of the series, but not its style), then the resolved neutral
`seriestype` picks the plotting function: `:path` → `Makie.lines!`, `:steppost` →
`Makie.stairs!(…; step=:post)`, `:scatter` → `Makie.scatter!`. The attributes the
chosen function rejects ([`_LINE_ONLY`](@ref), [`_MARKER_ONLY`](@ref)) are dropped;
`backend_kwargs` are forwarded last, as given.
"""
function _draw_one!(axis, s::Plotting.Series; user...)
    attrs, bk = Plotting._series_attributes(s, NamedTuple(user))
    st = get(attrs, :seriestype, :path)
    lbl = attrs.label
    lbl = (lbl isa AbstractString && isempty(lbl)) ? nothing : lbl
    drop = st === :scatter ? _LINE_ONLY : _MARKER_ONLY
    kw = merge(_translate_style(NamedTuple(p for p in pairs(attrs) if !(p[1] in drop))), bk)
    if st === :steppost
        Makie.stairs!(axis, s.x, s.y; step=:post, label=lbl, kw...)
    elseif st === :scatter
        Makie.scatter!(axis, s.x, s.y; label=lbl, kw...)
    else
        Makie.lines!(axis, s.x, s.y; label=lbl, kw...)
    end
    return axis
end

"""
$(TYPEDSIGNATURES)

Draw a reference line (`HLine` or `VLine`) into `axis` via `Makie.hlines!` / `vlines!`,
with style translation. Decorations carry no legend entry.
"""
function _draw_decoration!(axis, d::Plotting.HLine)
    Makie.hlines!(axis, d.value; _translate_style(d.style)...)
    return axis
end
function _draw_decoration!(axis, d::Plotting.VLine)
    Makie.vlines!(axis, d.value; _translate_style(d.style)...)
    return axis
end

"""
$(TYPEDSIGNATURES)

Fallback for a decoration the Makie backend cannot draw (see
[`CTBase.Plotting.AbstractDecoration`](@extref)).

# Throws
- [`CTBase.Exceptions.NotImplemented`](@extref): always.
"""
function _draw_decoration!(axis, d::Plotting.AbstractDecoration)
    return throw(
        Exceptions.NotImplemented(
            "the Makie backend cannot draw a $(nameof(typeof(d)))";
            required_method="CTBaseMakie._draw_decoration!(axis, ::$(nameof(typeof(d))))",
            suggestion="define _draw_decoration! for this decoration in the Makie extension",
            context="Makie rendering of a decoration",
        ),
    )
end

"""
$(TYPEDSIGNATURES)

Draw an [`CTBase.Plotting.Annotation`](@extref) into `axis` via `Makie.text!`. Its position
follows the axis limits: the relative ordinate is mapped onto `axis.finallimits`, and the
text is excluded from auto-limits, so it stays at the same height when the data change.
The neutral style gives `fontsize` (default `Plotting._ANNOTATION_FONT_SIZE`), `color` (default `:black`) and
`halign` / `valign` (both centred by default); `backend_kwargs` are forwarded.
"""
function _draw_decoration!(axis, a::Plotting.Annotation)
    pos = Makie.lift(axis.finallimits) do r
        return Makie.Point2f(a.x, r.origin[2] + a.y * r.widths[2])
    end
    bk = get(a.style, :backend_kwargs, NamedTuple())
    Makie.text!(
        axis,
        pos;
        text=a.text,
        fontsize=get(a.style, :fontsize, Plotting._ANNOTATION_FONT_SIZE),
        color=get(a.style, :color, :black),
        align=(get(a.style, :halign, :center), get(a.style, :valign, :center)),
        xautolimits=false,
        yautolimits=false,
        bk...,
    )
    return axis
end

# --- y-limits of an overlaid cell (CTBase.jl#686) ---------------------------

"""
The [`CTBase.Plotting.YLimsTrack`](@extref) of each axis whose y-limits the renderer
resolves itself (and pins): `render!` re-resolves them over the union of the data.
"""
const _TRACKS = WeakKeyDict{Any,Plotting.YLimsTrack}()

"""
$(TYPEDSIGNATURES)

Set the y-limits of `axis` from the track `tr`: pinned when the data are (near-)constant,
otherwise automatic, with room above the data for the annotations.
"""
function _apply_ylims!(axis, tr::Plotting.YLimsTrack)
    pinned = Plotting._guarded(tr)
    if pinned !== nothing
        Makie.ylims!(axis, pinned[1], pinned[2])
        return axis
    end
    Makie.ylims!(axis, nothing, nothing)
    Makie.reset_limits!(axis)
    if tr.headroom
        r = axis.finallimits[]
        lo, hi = r.origin[2], r.origin[2] + r.widths[2]
        Makie.ylims!(axis, lo, hi + Plotting._ANNOTATION_HEADROOM * (hi - lo))
    end
    return axis
end

# --- drawing one Axes -------------------------------------------------------

"""
$(TYPEDSIGNATURES)

Create a `Makie.Axis` at grid position `gp` for `ax`: title / labels / semantic
font sizes, the resolved y-limits (`ylims` in `axes_user` overrides the IR
default), and any forwarded [`_AXIS_USER_KEYS`](@ref) attribute.
"""
function _new_axis!(gp, ax::Plotting.Axes; axes_user=NamedTuple())
    extra = NamedTuple(p for p in pairs(axes_user) if !(p[1] in _RESERVED_AXES_KEYS))
    axis = Makie.Axis(
        gp;
        title=ax.title,
        xlabel=ax.xlabel,
        ylabel=ax.ylabel,
        titlesize=Plotting._TITLE_FONT_SIZE,
        xlabelsize=Plotting._LABEL_FONT_SIZE,
        ylabelsize=Plotting._LABEL_FONT_SIZE,
        extra...,
    )
    yl = haskey(axes_user, :ylims) ? axes_user[:ylims] : _resolve_ylims(ax)
    yl === nothing || Makie.ylims!(axis, yl[1], yl[2])
    return axis
end

"""
$(TYPEDSIGNATURES)

Draw every series of `ax` into `axis` in `z_order`, then its decorations.
`series_user` is forwarded to every series. When `overlay` is `false`, a legend is
added if the IR asks for one (`:group`), if `legend` forces it, or if a series
carries a non-empty label — from the IR or from a user `label=`; `overlay=true`
skips the legend (the target axis keeps its own).
"""
function _draw_into_axis!(
    axis,
    ax::Plotting.Axes;
    series_user=NamedTuple(),
    legend::Union{Bool,Symbol,Nothing}=nothing,
    overlay::Bool=false,
)
    order = sortperm(
        collect(1:length(ax.series));
        by=i -> Plotting._z_rank(Plotting._z_order(ax.series[i])),
    )
    for i in order
        _draw_one!(axis, ax.series[i]; series_user...)
    end
    for d in ax.decorations
        _draw_decoration!(axis, d)
    end
    overlay && return axis
    _labeled =
        !isempty(get(series_user, :label, "")) || any(!isempty(s.label) for s in ax.series)
    want_legend = legend === nothing ? (ax.legend || _labeled) : (legend !== false)
    if want_legend && _labeled
        if legend isa Symbol
            Makie.axislegend(axis; position=_legend_position(legend))
        else
            Makie.axislegend(axis)
        end
    end
    return axis
end

# --- recursive composition of the weighted tree ------------------------------

"""
$(TYPEDSIGNATURES)

Normalise weights `w` to a `Vector{Float64}` summing to 1.
"""
_normalized(w) = collect(Float64, w) ./ sum(w)

"""
$(TYPEDSIGNATURES)

Recursively render a layout `node` into the `Makie.GridLayout` `gl`.

- `Leaf` → one `Makie.Axis` at `gl[1, 1]`;
- `VBox` → children stacked in rows, `rowsize!(gl, i, Makie.Auto(wᵢ))` from the
  normalised weights;
- `HBox` → children side by side in columns, `colsize!(gl, j, Makie.Auto(wⱼ))`.

A single-child box is rendered directly into `gl` (it carries no geometry).
"""
function _render_node!(
    gl, node::Plotting.Leaf; series_user=NamedTuple(), axes_user=NamedTuple()
)
    axis = _new_axis!(gl[1, 1], node.axes; axes_user=axes_user)
    _draw_into_axis!(
        axis, node.axes; series_user=series_user, legend=get(axes_user, :legend, nothing)
    )
    pinned = haskey(axes_user, :ylims) || _resolve_ylims(node.axes) !== nothing
    pinned || _annotation_headroom!(axis, node.axes)
    tr = Plotting._ylims_track(node.axes; user_ylims=haskey(axes_user, :ylims))
    tr === nothing || (_TRACKS[axis] = tr)
    return gl
end

"""
$(TYPEDSIGNATURES)

Give `axis` some room above its data when `ax` holds annotations and its y-limits are
automatic (see `CTBase.Plotting._ANNOTATION_HEADROOM`), so that a text near the top does
not cover the curves.
"""
function _annotation_headroom!(axis, ax::Plotting.Axes)
    any(d -> d isa Plotting.Annotation, ax.decorations) || return axis
    Makie.reset_limits!(axis)
    r = axis.finallimits[]
    lo, hi = r.origin[2], r.origin[2] + r.widths[2]
    Makie.ylims!(axis, lo, hi + Plotting._ANNOTATION_HEADROOM * (hi - lo))
    return axis
end
function _render_node!(
    gl, node::Plotting.VBox; series_user=NamedTuple(), axes_user=NamedTuple()
)
    if length(node.children) == 1
        return _render_node!(
            gl, node.children[1]; series_user=series_user, axes_user=axes_user
        )
    end
    w = _normalized(node.weights)
    for (i, c) in enumerate(node.children)
        sub = gl[i, 1] = Makie.GridLayout()
        _render_node!(sub, c; series_user=series_user, axes_user=axes_user)
        Makie.rowsize!(gl, i, Makie.Auto(w[i]))
    end
    return gl
end
function _render_node!(
    gl, node::Plotting.HBox; series_user=NamedTuple(), axes_user=NamedTuple()
)
    if length(node.children) == 1
        return _render_node!(
            gl, node.children[1]; series_user=series_user, axes_user=axes_user
        )
    end
    w = _normalized(node.weights)
    for (j, c) in enumerate(node.children)
        sub = gl[1, j] = Makie.GridLayout()
        _render_node!(sub, c; series_user=series_user, axes_user=axes_user)
        Makie.colsize!(gl, j, Makie.Auto(w[j]))
    end
    return gl
end

# --- render / render! -------------------------------------------------------

"""
$(TYPEDSIGNATURES)

Populate the `Makie.Figure` `f` with `fig`: the weighted tree becomes nested
`GridLayout`s, `kwargs` are partitioned by [`_partition_user`](@ref), and a
non-`nothing` `fig.title` is added as a spanning `Makie.Label`. Returns `f`.
"""
function _render_into!(f::Makie.Figure, fig::Plotting.Figure; kwargs...)
    fig, rest = Plotting._resolve_labels(fig; kwargs...)
    series_user, axes_user = _partition_user(; rest...)
    root = f[1, 1] = Makie.GridLayout()
    _render_node!(root, fig.root; series_user=series_user, axes_user=axes_user)
    fig.title === nothing || Makie.Label(f[0, :], fig.title; fontsize=16, font=:bold)
    return f
end

"""
$(TYPEDSIGNATURES)

Render `fig` into a new `Makie.Figure` (Makie backend). Series attributes among
`kwargs` (`color`, `linewidth`, `linestyle`, `alpha`, …) are forwarded to every
series; axis attributes (`legend`, `ylims`, grid/scale/ticks) to every cell. The
figure size comes from [`CTBase.Plotting.default_size`](@extref).

Label keywords are resolved on the IR: `xlabel` replaces the x label of the cells
that carry one, `title` replaces the overall figure title, and `ylabel` is ignored
with a warning (each cell has its own y label).
"""
function Plotting.render(::Plotting.MakieBackend, fig::Plotting.Figure; kwargs...)
    return _render_into!(Makie.Figure(; size=Plotting.default_size(fig)), fig; kwargs...)
end

"""
$(TYPEDSIGNATURES)

Overlay `fig` onto an existing `Makie.Figure` `target`, pairing each leaf of the
layout tree with the target's `Makie.Axis` blocks in deterministic
[`CTBase.Plotting.leaves`](@extref) order; only series and decorations are added, the
axes are left untouched. An empty `target` (no axes yet) is filled as if by
[`CTBase.Plotting.render`](@extref).

The label keywords `title`, `xlabel` and `ylabel` have no effect on an existing axis: they are
ignored with a warning (they apply when `target` is empty).
"""
function Plotting.render!(
    ::Plotting.MakieBackend, target::Makie.Figure, fig::Plotting.Figure; kwargs...
)
    axs = [c for c in target.content if c isa Makie.Axis]
    isempty(axs) && return _render_into!(target, fig; kwargs...)
    Plotting._warn_overlay_labels(; kwargs...)
    series_user, _ = _partition_user(; kwargs...)
    for (i, leaf) in enumerate(Plotting.leaves(fig.root))
        i <= length(axs) || break
        _draw_into_axis!(axs[i], leaf.axes; series_user=series_user, overlay=true)
        tr = get(_TRACKS, axs[i], nothing)
        if tr !== nothing
            Plotting._extend!(tr, leaf.axes)
            _apply_ylims!(axs[i], tr)
        end
    end
    return target
end

end # module CTBaseMakie
