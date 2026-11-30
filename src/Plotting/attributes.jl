# =============================================================================
# attributes.jl — the precedence rule between the attributes of a series.
#
# A series is drawn with attributes from four layers. Every backend resolves them
# with `_series_attributes`, so that the rule is written, and tested, once:
#
#     defaults  <  IR label  <  render keywords  <  style  <  backend_kwargs
#
# Only the spelling of the keys is backend-specific (Plots has aliases: `lw`,
# `c`, …); a backend passes its own `canon` to map them to one name.
# =============================================================================

"""
$(TYPEDSIGNATURES)

Return the `NamedTuple` `nt` with every key `k` renamed `canon(k)`. When two keys of
`nt` have the same canonical name, the last one wins, as in a keyword call.
"""
function _canonical_keys(nt::NamedTuple, canon)
    out = NamedTuple()
    for (k, v) in pairs(nt)
        out = merge(out, NamedTuple{(canon(k)::Symbol,)}((v,)))
    end
    return out
end

"""
$(TYPEDSIGNATURES)

Resolve the attributes used to draw the series `s`, given the series keywords `user`
passed to [`CTBase.Plotting.render`](@extref) or [`CTBase.Plotting.render!`](@extref).

The layers are merged from the weakest to the strongest:

1. `s.defaults`: the defaults of the producer of the IR;
2. `label = s.label`: the label the IR gives the series;
3. `user`: the keywords of the call, common to every series of the figure;
4. `s.style`: what the user asked for this very series (e.g. `state_style`);
5. `backend_kwargs`, from `s.defaults` then `s.style`: raw backend attributes.

So a keyword of the call overrides a default of the producer, but not the style the
user gave to one group of series. Every key is first renamed by `canon` (the identity
by default): a backend with aliases maps them to one name, so that the precedence
does not depend on how an attribute is spelled. The result keeps the neutral keys
(`seriestype`, `z_order`, …) that the backend then translates or drops; it has no
`backend_kwargs` key.

# Returns
- `(attrs, backend_kwargs)`: two `NamedTuple`s, the resolved neutral attributes and
  the raw backend attributes, both with canonical keys.

# Example
```julia-repl
julia> using CTBase: Plotting

julia> s = Plotting.Series([0, 1], [0, 1]; style=(color=:blue,), defaults=(linewidth=2,));

julia> attrs, _ = Plotting._series_attributes(s, (linewidth=3, color=:red));

julia> attrs.linewidth, attrs.color
(3, :blue)
```
"""
function _series_attributes(s::Series, user::NamedTuple=NamedTuple(); canon=identity)
    strip(nt) = NamedTuple(p for p in pairs(nt) if p[1] !== :backend_kwargs)
    attrs = merge(
        _canonical_keys(strip(s.defaults), canon),
        _canonical_keys((label=s.label,), canon),
        _canonical_keys(strip(user), canon),
        _canonical_keys(strip(s.style), canon),
    )
    bk = merge(
        _canonical_keys(get(s.defaults, :backend_kwargs, NamedTuple()), canon),
        _canonical_keys(get(s.style, :backend_kwargs, NamedTuple()), canon),
    )
    return attrs, bk
end

"""
$(TYPEDSIGNATURES)

Return the `z_order` of the series `s` (`:back`, `:normal` or `:front`): the one of its
`style`, else the one of its `defaults`, else `:normal`. The keywords of the call do
not take part: the draw order belongs to the IR.
"""
_z_order(s::Series) = get(s.style, :z_order, get(s.defaults, :z_order, :normal))

"""
$(TYPEDSIGNATURES)

Map a `z_order` symbol to a numeric rank for draw-order sorting: `:back` → 0,
`:normal` → 1, `:front` → 2. Every backend draws the series of an
[`CTBase.Plotting.Axes`](@extref) by increasing rank.
"""
_z_rank(z::Symbol) =
    if z === :back
        0
    elseif z === :front
        2
    else
        1
    end
