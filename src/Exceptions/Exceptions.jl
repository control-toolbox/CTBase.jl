"""
    Exceptions

Enhanced exception system for CTBase with user-friendly error messages.

This module provides enriched exceptions compatible with CTBase but with additional
fields for better error reporting, suggestions, and context.

# Main Features

- **Enriched Exceptions**: `IncorrectArgument`, `PreconditionError`, etc. with optional fields
- **User-Friendly Display**: Clear, formatted error messages with emojis and sections
- **Rich Context**: Detailed information for debugging and problem resolution

# Usage

```julia
using CTBase

# Throw an enriched exception
throw(CTBase.Exceptions.IncorrectArgument(
    "Invalid input value";
    got="-5",
    expected="positive number",
    suggestion="use abs(x) or check input range",
    context="square root calculation"
))
```

# Organization

The Exceptions module is organized into thematic files:

- **types.jl**: Exception type definitions
- **location.jl**: Where the exception being displayed was thrown
- **display.jl**: Custom display functions for user-friendly error messages
"""
module Exceptions

using DocStringExtensions: TYPEDEF, TYPEDSIGNATURES
using ..Core: Core

# Type definitions
include("types.jl")

# Location of an exception
include("location.jl")

# Display functions
include("display.jl")

# Export public API
export CTException
export IncorrectArgument, PreconditionError, NotImplemented, ParsingError
export Issue
export AmbiguousDescription, ExtensionError, SolverFailure

end # module
