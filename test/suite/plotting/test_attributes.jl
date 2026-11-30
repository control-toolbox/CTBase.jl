module TestPlottingAttributes

# =============================================================================
# Unit tests of the precedence rule between the attribute layers of a series
# (src/Plotting/attributes.jl), without any backend:
#
#     defaults  <  IR label  <  render keywords  <  style  <  backend_kwargs
#
# The backends only add the spelling of the keys (`canon`); their parity on the
# same cases is checked in test_precedence.jl.
# =============================================================================

using Test: Test
using CTBase: Plotting

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# A toy alias map, standing for the one of a backend with aliases (Plots).
_toy_canon(k::Symbol) = k === :lw ? :linewidth : (k === :c ? :color : k)

function _series(; label="", style=NamedTuple(), defaults=NamedTuple())
    return Plotting.Series(
        [0.0, 1.0], [0.0, 1.0]; label=label, style=style, defaults=defaults
    )
end

function test_attributes()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "Plotting attributes" begin

        # ======================================================================
        # UNIT — _series_attributes: one row per pair of layers in conflict
        # ======================================================================
        Test.@testset "precedence between the layers" begin
            # (defaults, style, user) => expected linewidth
            cases = [
                ((linewidth=2,), NamedTuple(), NamedTuple()) => 2,   # default alone
                ((linewidth=2,), NamedTuple(), (linewidth=3,)) => 3, # user > default
                ((linewidth=2,), (linewidth=4,), NamedTuple()) => 4, # style > default
                (NamedTuple(), (linewidth=4,), (linewidth=3,)) => 4, # style > user
                ((linewidth=2,), (linewidth=4,), (linewidth=3,)) => 4, # all three
            ]
            for ((d, st, u), expected) in cases
                attrs, _ = Plotting._series_attributes(_series(; style=st, defaults=d), u)
                Test.@test attrs.linewidth == expected
            end
            # no layer sets it: absent, so the backend default applies
            attrs, bk = Plotting._series_attributes(_series())
            Test.@test !haskey(attrs, :linewidth)
            Test.@test attrs == (label="",)
            Test.@test bk == NamedTuple()
        end

        Test.@testset "layers merge attribute by attribute" begin
            s = _series(; style=(color=:blue,), defaults=(linewidth=2, alpha=0.5))
            attrs, _ = Plotting._series_attributes(s, (linewidth=3, linestyle=:dash))
            Test.@test attrs.color === :blue
            Test.@test attrs.linewidth == 3
            Test.@test attrs.alpha == 0.5
            Test.@test attrs.linestyle === :dash
        end

        Test.@testset "label: IR < user < style" begin
            attrs, _ = Plotting._series_attributes(_series(; label="x"))
            Test.@test attrs.label == "x"
            attrs, _ = Plotting._series_attributes(_series(; label="x"), (label="u",))
            Test.@test attrs.label == "u"
            attrs, _ = Plotting._series_attributes(
                _series(; label="x", style=(label="s",)), (label="u",)
            )
            Test.@test attrs.label == "s"
            # a label among the defaults does not hide the one of the IR
            attrs, _ = Plotting._series_attributes(
                _series(; label="x", defaults=(label="d",))
            )
            Test.@test attrs.label == "x"
        end

        Test.@testset "backend_kwargs: last, style over defaults, never from the call" begin
            s = _series(;
                style=(linewidth=4, backend_kwargs=(linewidth=5, fillalpha=0.1)),
                defaults=(backend_kwargs=(fillalpha=0.2, z=1),),
            )
            attrs, bk = Plotting._series_attributes(s, (backend_kwargs=(z=9,),))
            Test.@test !haskey(attrs, :backend_kwargs)
            Test.@test attrs.linewidth == 4
            Test.@test bk == (fillalpha=0.1, z=1, linewidth=5)
        end

        Test.@testset "neutral keys go through (seriestype, z_order)" begin
            s = _series(; style=(z_order=:front,), defaults=(seriestype=:steppost,))
            attrs, _ = Plotting._series_attributes(s, (seriestype=:scatter,))
            Test.@test attrs.seriestype === :scatter     # user > default
            Test.@test attrs.z_order === :front
            s2 = _series(; style=(seriestype=:path,), defaults=(seriestype=:steppost,))
            attrs2, _ = Plotting._series_attributes(s2, (seriestype=:scatter,))
            Test.@test attrs2.seriestype === :path       # style > user
        end

        Test.@testset "canonical keys: the precedence ignores the spelling" begin
            # an alias in one layer, the canonical name in another, both directions
            s = _series(; style=(c=:blue,), defaults=(linewidth=2,))
            attrs, _ = Plotting._series_attributes(s, (lw=3, color=:red); canon=_toy_canon)
            Test.@test attrs.linewidth == 3
            Test.@test attrs.color === :blue
            Test.@test !haskey(attrs, :lw)
            Test.@test !haskey(attrs, :c)
            s2 = _series(; style=(linewidth=4,), defaults=(lw=2,))
            attrs2, _ = Plotting._series_attributes(s2, (lw=3,); canon=_toy_canon)
            Test.@test attrs2.linewidth == 4
            # without canon, the two spellings stay two keys
            attrs3, _ = Plotting._series_attributes(s, (lw=3,))
            Test.@test haskey(attrs3, :lw) && haskey(attrs3, :c)
        end

        # ======================================================================
        # UNIT — helpers
        # ======================================================================
        Test.@testset "_canonical_keys: renames, last duplicate wins" begin
            Test.@test Plotting._canonical_keys((lw=1, alpha=0.5), _toy_canon) ==
                (linewidth=1, alpha=0.5)
            Test.@test Plotting._canonical_keys((lw=1, linewidth=2), _toy_canon) ==
                (linewidth=2,)
            Test.@test Plotting._canonical_keys(NamedTuple(), _toy_canon) == NamedTuple()
        end

        Test.@testset "_z_order: style, else defaults, never the call" begin
            Test.@test Plotting._z_order(_series()) === :normal
            Test.@test Plotting._z_order(_series(; defaults=(z_order=:back,))) === :back
            Test.@test Plotting._z_order(
                _series(; style=(z_order=:front,), defaults=(z_order=:back,))
            ) === :front
        end

        Test.@testset "_z_rank" begin
            Test.@test Plotting._z_rank(:back) == 0
            Test.@test Plotting._z_rank(:normal) == 1
            Test.@test Plotting._z_rank(:front) == 2
            Test.@test Plotting._z_rank(:other) == 1
        end
    end
    return nothing
end

end # module TestPlottingAttributes

test_attributes() = TestPlottingAttributes.test_attributes()
