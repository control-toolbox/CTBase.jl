# --- automatic y-limits of a cell that is overlaid ----------------------------------
#
# A renderer pins numeric y-limits on a cell in two cases (a near-constant series with
# `:auto_guarded`, and the headroom above the data of a cell holding annotations), which
# the backend can no longer widen when a series is added by `render!`. The renderer keeps
# one `YLimsTrack` per such cell: the range of the data drawn so far, so that the limits
# are re-resolved over the union of the data (CTBase.jl#686).

"""
$(TYPEDEF)

State kept by a renderer for a cell whose y-limits it resolves itself: the range of the
data drawn so far, whether the near-constant guard applies (`ylims = :auto_guarded`) and
whether the cell holds annotations (room above the data).

# Fields
$(TYPEDFIELDS)
"""
mutable struct YLimsTrack
    "lowest ordinate drawn so far"
    lo::Float64
    "highest ordinate drawn so far"
    hi::Float64
    "the guard against a collapsed axis applies"
    guard::Bool
    "the cell holds annotations: leave room above the data"
    headroom::Bool
end

"""
$(TYPEDSIGNATURES)

The finite ordinates of the series of `ax`, as `(lo, hi)`; `(Inf, -Inf)` when there is none.
"""
function _data_range(ax::Axes)
    lo, hi = Inf, -Inf
    for s in ax.series
        for y in s.y
            y isa Real && isfinite(y) || continue
            lo = min(lo, Float64(y))
            hi = max(hi, Float64(y))
        end
    end
    return lo, hi
end

"""
$(TYPEDSIGNATURES)

The [`YLimsTrack`](@ref) of the cell `ax`, or `nothing` when the renderer does not resolve
its y-limits itself, that is when `ylims` is a tuple or `nothing`, when `user_ylims`
(`ylims` given by the user) is true, or when nothing is pinned (plain `:auto` without
annotations).
"""
function _ylims_track(ax::Axes; user_ylims::Bool=false)
    (user_ylims || !(ax.ylims === :auto || ax.ylims === :auto_guarded)) && return nothing
    guard = ax.ylims === :auto_guarded
    headroom = any(d -> d isa Annotation, ax.decorations)
    (guard || headroom) || return nothing   # plain automatic limits: the backend widens them
    lo, hi = _data_range(ax)
    return YLimsTrack(lo, hi, guard, headroom)
end

"""
$(TYPEDSIGNATURES)

Extend `tr` with the data of the overlaid cell `ax`. Return the limits to pin
(`(lo - 1, hi + 1)` when the union of the data is (near-)constant and the guard applies),
or `nothing` when the backend must scale automatically, then add the room for annotations
if [`CTBase.Plotting.YLimsTrack`](@ref)`.headroom`.
"""
function _extend!(tr::YLimsTrack, ax::Axes)
    lo, hi = _data_range(ax)
    tr.lo = min(tr.lo, lo)
    tr.hi = max(tr.hi, hi)
    tr.headroom |= any(d -> d isa Annotation, ax.decorations)
    return _guarded(tr)
end

"""
$(TYPEDSIGNATURES)

Y-range guard for a (near-)constant range: `(lo - 1, hi + 1)` so that the axis does not
collapse to a line, `nothing` otherwise (also when there is no finite data).
"""
function _guard_range(lo::Real, hi::Real)
    isfinite(lo) && isfinite(hi) || return nothing
    return (hi - lo) ≤ 1e-8 ? (Float64(lo) - 1.0, Float64(hi) + 1.0) : nothing
end

"""
$(TYPEDSIGNATURES)

The guarded limits of the data of `tr` when the guard applies, `nothing` otherwise.
"""
_guarded(tr::YLimsTrack) = tr.guard ? _guard_range(tr.lo, tr.hi) : nothing
