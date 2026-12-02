"""
    CTBaseForwardDiff

Package extension ordering the ForwardDiff tags of the functions that
`CTBase.Differentiation` differentiates.

Activated automatically when `ForwardDiff` is loaded together with `CTBase`.

ForwardDiff orders the tags of nested `Dual` numbers by a counter, `ForwardDiff.tagcount`,
which a `@generated` function increments. The count of a tag computed while a package was
precompiling is stored in its package image, and the counter starts again from zero in a
new session: an outer tag can then count more than the inner tag of a function
differentiated inside it, and ForwardDiff throws "Cannot determine ordering of Dual tags"
(JuliaDiff/ForwardDiff.jl#714). This happens with the tag of NonlinearSolve and the
gradients of a flow (control-toolbox/CTBase.jl#680).

The order of two tags is known from their types when one is nested in the other: the tag
`Tag{F, V}` of a function differentiated at a `Dual{T}` value, `V <: Dual{T}`, is inside
`T`. This extension orders by nesting the tags of [`CTBase.Differentiation.ADFunction`](@extref),
the functions that CTBase gives to the AD backend, and falls back on the counter otherwise.
"""
module CTBaseForwardDiff

using DocStringExtensions: TYPEDSIGNATURES
using CTBase: Differentiation
using ForwardDiff: ForwardDiff

const Tag = ForwardDiff.Tag
const Dual = ForwardDiff.Dual

"""
$(TYPEDSIGNATURES)

Whether the value type `V` of a tag holds `Dual` numbers of the tag `T`, at any depth.
"""
_nested_in(::Type{V}, ::Type{T}) where {V,T} = false
function _nested_in(::Type{Dual{S,W,N}}, ::Type{T}) where {S,W,N,T}
    return S === T || _nested_in(W, T)
end

"""
$(TYPEDSIGNATURES)

Whether the tag `T1` is outside the tag `T2`: by nesting when one value type holds `Dual`
numbers of the other tag, by ForwardDiff's counter otherwise.
"""
function _precedes(::Type{Tag{F1,V1}}, ::Type{Tag{F2,V2}}) where {F1,V1,F2,V2}
    _nested_in(V2, Tag{F1,V1}) && return true
    _nested_in(V1, Tag{F2,V2}) && return false
    return ForwardDiff.tagcount(Tag{F1,V1}) < ForwardDiff.tagcount(Tag{F2,V2})
end

const AD = Differentiation.ADFunction

@inline function ForwardDiff.:≺(
    ::Type{Tag{F1,V1}}, ::Type{Tag{F2,V2}}
) where {F1,V1,F2<:AD,V2}
    return _precedes(Tag{F1,V1}, Tag{F2,V2})
end
@inline function ForwardDiff.:≺(
    ::Type{Tag{F1,V1}}, ::Type{Tag{F2,V2}}
) where {F1<:AD,V1,F2,V2}
    return _precedes(Tag{F1,V1}, Tag{F2,V2})
end
@inline function ForwardDiff.:≺(
    ::Type{Tag{F1,V1}}, ::Type{Tag{F2,V2}}
) where {F1<:AD,V1,F2<:AD,V2}
    return _precedes(Tag{F1,V1}, Tag{F2,V2})
end

end # module
