"""
Unit tests for `Differentiation.as_ad_backend`: a strategy is returned as it is, an ADTypes
backend is wrapped in a `DifferentiationInterface{CPU}` (control-toolbox/CTBase.jl#676).
"""

module TestAsADBackend

using Test: Test
using CTBase: Differentiation
using CTBase: Strategies
using ADTypes: ADTypes

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# ==============================================================================
# Fake strategy (at module top-level, TST3)
# ==============================================================================

struct FakeADBackend <: Differentiation.AbstractADBackend
    options::Strategies.StrategyOptions
end
FakeADBackend() = FakeADBackend(Strategies.StrategyOptions())

function test_as_ad_backend()
    DI = Differentiation.DifferentiationInterface
    Test.@testset "as_ad_backend" verbose = VERBOSE showtiming = SHOWTIMING begin
        Test.@testset "Unit: a strategy is returned as it is" begin
            b = DI()
            Test.@test Differentiation.as_ad_backend(b) === b
            g = DI{Strategies.GPU}()
            Test.@test Differentiation.as_ad_backend(g) === g
            f = FakeADBackend()
            Test.@test Differentiation.as_ad_backend(f) === f
        end

        Test.@testset "Unit: an ADTypes backend is wrapped (CPU)" begin
            t = ADTypes.AutoForwardDiff(; chunksize=1)
            b = Differentiation.as_ad_backend(t)
            Test.@test b isa DI{Strategies.CPU}
            Test.@test Differentiation.ad_backend(b) === t
            Test.@test Strategies.parameter(typeof(b)) == Strategies.CPU

            # any ADTypes backend, not only ForwardDiff
            fd = ADTypes.AutoFiniteDiff()
            Test.@test Differentiation.ad_backend(Differentiation.as_ad_backend(fd)) === fd
        end

        Test.@testset "Unit: same strategy as the explicit construction" begin
            t = ADTypes.AutoForwardDiff()
            Test.@test Differentiation.ad_backend(Differentiation.as_ad_backend(t)) ===
                Differentiation.ad_backend(DI(; ad_backend=t))
        end

        Test.@testset "Unit: type stability" begin
            Test.@inferred Differentiation.as_ad_backend(DI())
            # The constructor of DifferentiationInterface infers its parameter, not the exact
            # type of its options (known at run time): the conversion runs when a backend is
            # built, not in a hot path, so the parameter is what must be inferred.
            Test.@inferred DI{Strategies.CPU} Differentiation.as_ad_backend(
                ADTypes.AutoForwardDiff()
            )
        end

        Test.@testset "Error: anything else is a MethodError" begin
            Test.@test_throws MethodError Differentiation.as_ad_backend(:forwarddiff)
            Test.@test_throws MethodError Differentiation.as_ad_backend(nothing)
        end
    end
end

end # module

test_as_ad_backend() = TestAsADBackend.test_as_ad_backend()
