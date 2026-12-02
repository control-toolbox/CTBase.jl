"""
$(TYPEDEF)

Abstract supertype for tags used to select a particular implementation of
`track_documentation_build`.

Concrete subtypes identify a specific backend that provides the actual progress
reporting logic.

# Example

```julia-repl
julia> using CTBase

julia> CTBase.DevTools.DocumenterProgressTag() isa CTBase.DevTools.AbstractDocumenterProgressTag
true
```

See also: [`CTBase.DevTools.DocumenterProgressTag`](@extref)
"""
abstract type AbstractDocumenterProgressTag end

"""
$(TYPEDEF)

Concrete tag type used to dispatch to the `DocumenterProgress` extension.

Instances of this type are passed to `track_documentation_build` to enable the
Documenter-based progress report when the extension is available.

# Example

```julia-repl
julia> using CTBase

julia> tag = CTBase.DevTools.DocumenterProgressTag()
CTBase.DevTools.DocumenterProgressTag()
```

See also: [`CTBase.DevTools.AbstractDocumenterProgressTag`](@extref)
"""
struct DocumenterProgressTag <: AbstractDocumenterProgressTag end

"""
$(TYPEDSIGNATURES)

Report the progress of a documentation build: which page is being expanded, how long
each page takes, and a summary of where the time goes.

This method is an **extension point**: the default implementation throws a
`CTBase.Exceptions.ExtensionError` unless a backend extension providing the actual
implementation is loaded (e.g. the `DocumenterProgress` extension).

# Keyword Arguments

Forwarded to the active backend implementation.

# Throws

- `CTBase.Exceptions.ExtensionError`: If no backend extension is loaded.

# Example

```julia
using CTBase
# Requires the DocumenterProgress extension (load Documenter)
# track_documentation_build(; critical_share=0.5)
```
"""
function track_documentation_build(::AbstractDocumenterProgressTag; kwargs...)
    return throw(
        Exceptions.ExtensionError(
            :Documenter;
            feature="documentation build progress report",
            context="build tracking",
        ),
    )
end

"""
$(TYPEDSIGNATURES)

Convenience wrapper for `track_documentation_build` using the default backend tag.

# Keyword Arguments

Forwarded to `track_documentation_build(DocumenterProgressTag(); kwargs...)`.

# Throws

- `CTBase.Exceptions.ExtensionError`: If the required backend extension is not loaded.

# Example

```julia
using CTBase
# track_documentation_build()
```
"""
function track_documentation_build(; kwargs...)
    return track_documentation_build(DocumenterProgressTag(); kwargs...)
end
