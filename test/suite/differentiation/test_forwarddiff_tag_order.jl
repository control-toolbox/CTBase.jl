"""
Tests for the ordering of the ForwardDiff tags of `Differentiation.ADFunction`
(extension `CTBaseForwardDiff`, control-toolbox/CTBase.jl#680).

An outer tag whose count was computed while another package was precompiling counts more
than the tags created at run time (JuliaDiff/ForwardDiff.jl#714). The tests emulate it with
a tag of their own whose `tagcount` is high, so that they fail without the extension in any
session, whatever ran before.
"""
module TestForwardDiffTagOrder

using Test: Test
using ForwardDiff: ForwardDiff
using DifferentiationInterface: DifferentiationInterface   # activates CTBaseDifferentiationInterface
using CTBase: CTBase
using CTBase: Differentiation

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# ==============================================================================
# An outer tag counted high, as a tag counted while precompiling another package
# (at module top-level — world-age rule)
# ==============================================================================

struct HighOuter end
struct HighMiddle end
const T_OUT = ForwardDiff.Tag{HighOuter,Float64}
ForwardDiff.tagcount(::Type{ForwardDiff.Tag{HighOuter,Float64}}) = UInt(1_000_000)
const T_MID = ForwardDiff.Tag{HighMiddle,ForwardDiff.Dual{T_OUT,Float64,1}}
ForwardDiff.tagcount(::Type{T_MID}) = UInt(2_000_000)

outer(x) = ForwardDiff.Dual{T_OUT}(x, 1.0)
outer_derivative(d) = ForwardDiff.partials(d)[1]

_backend() = Differentiation.DifferentiationInterface()

function test_forwarddiff_tag_order()
    Test.@testset "ForwardDiff tag order" verbose = VERBOSE showtiming = SHOWTIMING begin

        # ======================================================================
        # Unit: the extension and the order of the tags
        # ======================================================================

        Test.@testset "extension loaded" begin
            Test.@test !isnothing(Base.get_extension(CTBase, :CTBaseForwardDiff))
        end

        Test.@testset "ADFunction calls the wrapped function" begin
            g = Differentiation.ADFunction(x -> 2x)
            Test.@test g(3) == 6
            Test.@test g isa Function
        end

        Test.@testset "nested tag: inside the outer tag, whatever the counts" begin
            T_in = ForwardDiff.Tag{
                Differentiation.ADFunction{typeof(sin)},ForwardDiff.Dual{T_OUT,Float64,1}
            }
            Test.@test ForwardDiff.tagcount(T_in) < ForwardDiff.tagcount(T_OUT)
            Test.@test ForwardDiff.:≺(T_OUT, T_in)
            Test.@test !ForwardDiff.:≺(T_in, T_OUT)
        end

        Test.@testset "nested two levels deep" begin
            V = ForwardDiff.Dual{T_MID,ForwardDiff.Dual{T_OUT,Float64,1},1}
            T_in = ForwardDiff.Tag{Differentiation.ADFunction{typeof(cos)},V}
            Test.@test ForwardDiff.:≺(T_OUT, T_in)
            Test.@test !ForwardDiff.:≺(T_in, T_OUT)
            Test.@test ForwardDiff.:≺(T_MID, T_in)
            Test.@test !ForwardDiff.:≺(T_in, T_MID)
        end

        Test.@testset "not nested: the counter decides" begin
            T_in = ForwardDiff.Tag{Differentiation.ADFunction{typeof(tan)},Float64}
            Test.@test ForwardDiff.:≺(T_in, T_OUT) ==
                (ForwardDiff.tagcount(T_in) < ForwardDiff.tagcount(T_OUT))
            Test.@test ForwardDiff.:≺(T_OUT, T_in) ==
                (ForwardDiff.tagcount(T_OUT) < ForwardDiff.tagcount(T_in))
        end

        # ======================================================================
        # Integration: a CTBase derivative inside an outer ForwardDiff derivative
        # ======================================================================

        # h(x) = d/dy sin(x y) at y = x = x cos(x²), so h'(x) = cos(x²) - 2x² sin(x²).
        h(x) = Differentiation.gradient(_backend(), y -> sin(x * y), x)
        dh(x) = cos(x^2) - 2x^2 * sin(x^2)

        Test.@testset "scalar: gradient at a Dual of the high outer tag" begin
            x = 0.7
            d = h(outer(x))
            Test.@test ForwardDiff.value(d) ≈ x * cos(x^2)
            Test.@test outer_derivative(d) ≈ dh(x)
        end

        Test.@testset "vector: gradient at Duals of the high outer tag" begin
            # k(x) = ∇_y (x · y)² at y = [x, 2x], first component: 2 (x·y) x = 10 x³.
            x = 0.4
            k(x) = Differentiation.gradient(
                _backend(), y -> (x * y[1] + 2x * y[2])^2, [x, 2x]
            )[1]
            d = k(outer(x))
            Test.@test ForwardDiff.value(d) ≈ 10x^3
            Test.@test outer_derivative(d) ≈ 30x^2
        end

        Test.@testset "differentiate: a slot at a Dual of the high outer tag" begin
            # d/dy (x y²) at y = x = 2x², derivative 4x.
            x = 1.3
            d = Differentiation.differentiate(
                _backend(), (x_, y_) -> x_ * y_^2, Val(2), outer(x), outer(x)
            )
            Test.@test ForwardDiff.value(d) ≈ 2x^2
            Test.@test outer_derivative(d) ≈ 4x
        end

        Test.@testset "agrees with ForwardDiff.derivative of the outer function" begin
            x = 0.9
            Test.@test ForwardDiff.derivative(h, x) ≈ dh(x)
            Test.@test outer_derivative(h(outer(x))) ≈ ForwardDiff.derivative(h, x)
        end
    end
end

end # module

# CRITICAL: Redefine in outer scope for TestRunner
test_forwarddiff_tag_order() = TestForwardDiffTagOrder.test_forwarddiff_tag_order()
