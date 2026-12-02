"""
Documentation build progress backend for CTBase.

This extension implements `CTBase.DevTools.track_documentation_build`: while Documenter
expands the pages of a build, it reports which page is running, how long each page takes
(and how much of that is compilation), then summarises where the time goes.

The tracker does not redefine any Documenter method: it adds its own stages to the
Documenter pipeline through the `Selectors` extension points, as `DocumenterReference`
does for the API reference.
"""
module DocumenterProgress

using CTBase: CTBase
using CTBase: DevTools
using CTBase: Exceptions
using CTBase: Options
using DocStringExtensions: TYPEDEF, TYPEDSIGNATURES
using Documenter: Documenter

include("options.jl")
include("stages.jl")
include("report.jl")
include("entry_point.jl")

end
