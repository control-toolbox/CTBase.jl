# ==============================================================================
# Differentiation — AD Backend Strategies for Hamiltonian Gradients
# ==============================================================================

"""
Module `CTBase.Differentiation` provides automatic differentiation backend strategies
for computing gradients of scalar Hamiltonian functions.

## Architecture

The module defines an abstract contract `AbstractADBackend` with the following methods:
- `ad_backend(backend)` → the wrapped ADTypes backend (resolved in core)
- `as_ad_backend(x)` → a strategy from a strategy (identity) or from an ADTypes backend
- `check_backend(backend)` → throws an `ExtensionError` if the package of the wrapped
  backend is not loaded (no-op in core, implemented by the extension)
- `hamiltonian_gradient(backend, h, t, x, p, v)` → (∂H/∂x, ∂H/∂p)
- `variable_gradient(backend, h, t, x, p, v)` → ∂H/∂v
- `pseudo_hamiltonian_gradient(backend, h̃, t, x, p, u, v)` → (∂H̃/∂x, ∂H̃/∂p)
- `pseudo_hamiltonian_control_gradient(backend, h̃, t, x, p, u, v)` → ∂H̃/∂u
- `pseudo_variable_gradient(backend, h̃, t, x, p, u, v)` → ∂H̃/∂v (control u held constant)
- `gradient(backend, f, x)` → ∇f (extension contract)
- `derivative(backend, g, t)` → dg/dt (extension contract)
- `differentiate(backend, f, ::Val{Slot}, active, consts...)` → partial derivative at slot
- `pushforward(backend, f, ::Val{Slot}, x, dx, consts...)` → JVP along direction dx

The concrete strategy `DifferentiationInterface` wraps DifferentiationInterface.jl backends
(e.g., `AutoForwardDiff()`) and stores them in its `:ad_backend` option.

## Dependencies

- `ADTypes.jl` (hard dependency) — provides `AutoForwardDiff` type
- `CTBase.Data` — `AbstractHamiltonian` in the gradient contract signatures
- `CTBase.Strategies` — strategy contract
- `CTBase.Exceptions` — `NotImplemented` for stub methods

## Extension

Gradient computation requires the `CTBaseDifferentiationInterface` extension,
which implements the contract methods using `DifferentiationInterface.gradient`
and friends. It is loaded automatically when `DifferentiationInterface` is loaded
together with `CTBase`.

Before differentiating, the extension adjusts the AD inputs with `_materialize`, dispatched
on the ADTypes backend. The `CTBaseMooncake` extension (loaded with `Mooncake`) overloads it
for `AutoMooncake` to replace a view of a host array by a dense copy, for which Mooncake
returns an array gradient rather than a structural tangent.

## Exports

- `AbstractADBackend`
- `DifferentiationInterface`
- `ad_backend`
- `as_ad_backend`
- `check_backend`
- `hamiltonian_gradient`
- `variable_gradient`
- `gradient`
- `derivative`
- `differentiate`
- `pushforward`
"""
module Differentiation

# ==============================================================================
# External Imports
# ==============================================================================

using ADTypes: ADTypes
using DocStringExtensions: TYPEDEF, TYPEDSIGNATURES
using ..Data
using ..Exceptions
using ..Strategies

# ==============================================================================
# Includes (in dependency order)
# ==============================================================================

include(joinpath(@__DIR__, "default.jl"))
include(joinpath(@__DIR__, "abstract_ad_backend.jl"))
include(joinpath(@__DIR__, "materialize.jl"))
include(joinpath(@__DIR__, "ad_function.jl"))
include(joinpath(@__DIR__, "differentiation_interface.jl"))

# ==============================================================================
# Exports
# ==============================================================================

export AbstractADBackend
export DifferentiationInterface
export ad_backend
export as_ad_backend
export check_backend
export hamiltonian_gradient
export pseudo_hamiltonian_gradient
export pseudo_hamiltonian_control_gradient
export variable_gradient
export pseudo_variable_gradient
export gradient
export derivative
export differentiate
export pushforward

end # module
