module TestPlottingPrecedence

# =============================================================================
# Parity of the Plots and Makie backends on the precedence rule of the series
# attributes (issue #672):
#
#     defaults  <  render keywords  <  style  <  backend_kwargs
#
# One table of cases is drawn with both backends and read back from the native
# objects (`Plots.Series`, Makie plots), so a backend that departs from the rule —
# or from the other backend — fails here. The rule itself is unit-tested without
# backend in test_attributes.jl.
# =============================================================================

using Test: Test
using CTBase: Plotting
using Plots: Plots
using CairoMakie: CairoMakie
using CairoMakie: Makie

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# One series in one cell, with the given layers, plus a decoration.
function _figure(; style=NamedTuple(), defaults=NamedTuple(), label="")
    s = Plotting.Series([0.0, 1.0, 2.0], [1.0, 2.0, 0.0]; label, style, defaults)
    hl = Plotting.HLine(0.5; style=(color=:gray, linewidth=1, z_order=:back))
    return Plotting.Figure(Plotting.Leaf(Plotting.Axes([s]; decorations=[hl])))
end

# --- reading back the drawn series, the same way for both backends -----------

const BACKENDS = (Plotting.PlotsBackend(), Plotting.MakieBackend())

_name(::Plotting.PlotsBackend) = "Plots"
_name(::Plotting.MakieBackend) = "Makie"

# The drawn curves (decorations excluded), in draw order.
# Plots stores a reference line (`hline!` / `vline!`) as a `:straightline` series.
_curves(p::Plots.Plot) = [s for s in p.series_list if s[:seriestype] !== :straightline]
function _curves(f::Makie.Figure)
    ax = only(c for c in f.content if c isa Makie.Axis)
    return [
        pl for pl in ax.scene.plots if pl isa Union{Makie.Lines,Makie.Stairs,Makie.Scatter}
    ]
end
_decorations(p::Plots.Plot) = [s for s in p.series_list if s[:seriestype] === :straightline]
function _decorations(f::Makie.Figure)
    ax = only(c for c in f.content if c isa Makie.Axis)
    return [pl for pl in ax.scene.plots if pl isa Makie.HLines]
end

# Plots expands a `:steppost` series into a `:path` through a recipe: n points become a
# staircase of 2n - 1 points, with each value repeated at the next abscissa.
function _kind(s::Plots.Series)
    st = s[:seriestype]
    st === :path || return st
    x, y = s[:x], s[:y]
    n = (length(x) + 1) ÷ 2
    stairs =
        length(x) == 2n - 1 &&
        n > 1 &&
        all(x[2k] == x[2k + 1] && y[2k] == y[2k - 1] for k in 1:(n - 1))
    return stairs ? :steppost : :path
end
_kind(::Makie.Lines) = :path
_kind(::Makie.Stairs) = :steppost
_kind(::Makie.Scatter) = :scatter

_linewidth(s::Plots.Series) = Float64(s[:linewidth])
_linewidth(pl::Makie.AbstractPlot) = Float64(pl.linewidth[])
function _color(s::Plots.Series)
    return Makie.to_color(s[:seriestype] === :scatter ? s[:markercolor] : s[:linecolor])
end
_color(pl::Makie.AbstractPlot) = Makie.to_color(pl.color[])
_label(s::Plots.Series) = s[:label]
_label(pl::Makie.AbstractPlot) = something(pl.label[], "")

_read(x, attr::Symbol) =
    if attr === :linewidth
        _linewidth(x)
    elseif attr === :color
        _color(x)
    elseif attr === :label
        _label(x)
    else
        _kind(x)
    end

_expected(attr::Symbol, v) = attr === :color ? Makie.to_color(v) : v

# --- the table: (name, layers, keywords of the call, attribute, expected) ----

const CASES = [
    # issue #672, part 1: a default of the producer yields to the keyword of the call
    ("default alone", (defaults=(linewidth=2,),), (;), :linewidth, 2.0),
    ("call > default", (defaults=(linewidth=2,),), (linewidth=3,), :linewidth, 3.0),
    # issue #672, part 2: the style of the series wins over the keyword of the call
    ("style > call (color)", (style=(color=:blue,),), (color=:red,), :color, :blue),
    (
        "style > call > default",
        (style=(linewidth=4,), defaults=(linewidth=2,)),
        (linewidth=3,),
        :linewidth,
        4.0,
    ),
    (
        "style > default",
        (style=(linewidth=4,), defaults=(linewidth=2,)),
        (;),
        :linewidth,
        4.0,
    ),
    ("call alone", (;), (color=:red,), :color, :red),
    # backend_kwargs: last word
    (
        "backend_kwargs > call",
        (style=(backend_kwargs=(linewidth=5,),),),
        (linewidth=3,),
        :linewidth,
        5.0,
    ),
    # label: IR < call < style
    ("IR label", (label="x",), (;), :label, "x"),
    ("call > IR label", (label="x",), (label="u",), :label, "u"),
    ("style > call (label)", (label="x", style=(label="s",)), (label="u",), :label, "s"),
    # seriestype: same three layers
    (
        "default seriestype",
        (defaults=(seriestype=:steppost,),),
        (;),
        :seriestype,
        :steppost,
    ),
    (
        "call > default seriestype",
        (defaults=(seriestype=:steppost,),),
        (seriestype=:scatter,),
        :seriestype,
        :scatter,
    ),
    (
        "style > call seriestype",
        (style=(seriestype=:steppost,),),
        (seriestype=:scatter,),
        :seriestype,
        :steppost,
    ),
    (
        "style > default seriestype",
        (style=(seriestype=:path,), defaults=(seriestype=:steppost,)),
        (;),
        :seriestype,
        :path,
    ),
]

function test_precedence()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "Plotting precedence" begin

        # ======================================================================
        # CONTRACT — both backends follow the same rule on the same IR
        # ======================================================================
        for b in BACKENDS
            Test.@testset "$(_name(b)): $name" for (name, layers, user, attr, want) in CASES
                c = only(_curves(Plotting.render(b, _figure(; layers...); user...)))
                Test.@test _read(c, attr) == _expected(attr, want)
            end
        end

        Test.@testset "$(_name(b)): render! overlay follows the same rule" for b in BACKENDS
            target = Plotting.render(b, _figure())
            fig = _figure(; style=(color=:blue,), defaults=(linewidth=2,))
            Plotting.render!(b, target, fig; linewidth=3, color=:red)
            c = last(_curves(target))
            Test.@test _linewidth(c) == 3.0
            Test.@test _color(c) == Makie.to_color(:blue)
        end

        Test.@testset "$(_name(b)): keywords of the call do not reach decorations" for b in
                                                                                       BACKENDS

            d = only(_decorations(Plotting.render(b, _figure(); linewidth=3, color=:red)))
            Test.@test _linewidth(d) == 1.0
            Test.@test _color(d) == Makie.to_color(:gray)
        end

        Test.@testset "$(_name(b)): z_order from defaults or style, not the call" for b in
                                                                                      BACKENDS

            s1 = Plotting.Series([0.0, 1.0], [0.0, 1.0]; label="a")
            s2 = Plotting.Series(
                [0.0, 1.0], [1.0, 0.0]; label="b", defaults=(z_order=:back,)
            )
            s3 = Plotting.Series(
                [0.0, 1.0],
                [1.0, 1.0];
                label="c",
                style=(z_order=:front,),
                defaults=(z_order=:back,),
            )
            f = Plotting.Figure(Plotting.Leaf(Plotting.Axes([s1, s2, s3])))
            Test.@test [_label(c) for c in _curves(Plotting.render(b, f))] == ["b", "a", "c"]
        end

        # ======================================================================
        # CONTRACT — Plots: the precedence ignores the spelling (aliases)
        # ======================================================================
        Test.@testset "Plots: aliases and canonical names are one attribute" begin
            b = Plotting.PlotsBackend()
            cases = [
                ((defaults=(linewidth=2,),), (lw=3,), :linewidth, 3.0),
                ((defaults=(lw=2,),), (linewidth=3,), :linewidth, 3.0),
                ((style=(lw=4,),), (linewidth=3,), :linewidth, 4.0),
                ((style=(linewidth=4,),), (lw=3,), :linewidth, 4.0),
                ((style=(color=:blue,),), (c=:red,), :color, :blue),
                ((style=(c=:blue,),), (color=:red,), :color, :blue),
                ((style=(seriescolor=:blue,),), (color=:red,), :color, :blue),
            ]
            for (layers, user, attr, want) in cases
                c = only(_curves(Plotting.render(b, _figure(; layers...); user...)))
                Test.@test _read(c, attr) == _expected(attr, want)
            end
        end

        # ======================================================================
        # CONTRACT — Makie: a keyword the plot type rejects is dropped, no crash
        # ======================================================================
        Test.@testset "Makie: keywords foreign to the plot type are dropped" begin
            b = Plotting.MakieBackend()
            for (st, user, kind) in [
                (:scatter, (linewidth=3,), Makie.Scatter),
                (:scatter, (linestyle=:dash,), Makie.Scatter),
                (:path, (marker=:circle,), Makie.Lines),
                (:path, (markersize=4,), Makie.Lines),
                (:steppost, (marker=:circle, markersize=4), Makie.Stairs),
            ]
                f = Plotting.render(b, _figure(; style=(seriestype=st,)); user...)
                Test.@test only(_curves(f)) isa kind
            end
            # the attributes the plot type accepts still apply
            f = Plotting.render(b, _figure(; style=(seriestype=:scatter,)); markersize=4)
            Test.@test all(==(4), only(_curves(f)).markersize[])   # one size per point
            f = Plotting.render(b, _figure(); linestyle=:dash, marker=:circle)
            dash = only(_curves(Plotting.render(b, _figure(; style=(linestyle=:dash,)))))
            Test.@test only(_curves(f)).linestyle[] == dash.linestyle[]
            Test.@test only(_curves(Plotting.render(b, _figure()))).linestyle[] !=
                dash.linestyle[]
        end

        Test.@testset "Makie: an invisible series stays invisible" begin
            # a producer hides a placeholder curve with alpha = 0 in its style
            f = Plotting.render(
                Plotting.MakieBackend(), _figure(; style=(alpha=0.0,)); alpha=1.0
            )
            Test.@test only(_curves(f)).alpha[] == 0.0
        end
    end
    return nothing
end

end # module TestPlottingPrecedence

test_precedence() = TestPlottingPrecedence.test_precedence()
