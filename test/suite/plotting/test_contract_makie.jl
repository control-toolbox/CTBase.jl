module TestPlottingContractMakie

# =============================================================================
# Contract tests for the Makie backend (CTBaseMakie extension).
#
# Loaded with CairoMakie so `Makie` is present and the extension is active.
# The IR itself is tested in test_ir / test_lowering; here we check that
# `Plotting.render(MakieBackend(), fig)` turns the weighted tree into a laid-out
# `Makie.Figure` with the right axes, weights, size, title, series types,
# decorations and forwarded attributes, that `render!` overlays onto an existing
# figure, and that an unknown backend errors as specified. Parity target:
# test_contract.jl (the Plots backend) on the same `_figure()` IR.
# =============================================================================

using Test: Test
using CTBase: Plotting
using CTBase: Exceptions
using CairoMakie: CairoMakie
using CairoMakie: Makie

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# Fake backend at module top level (TST3: fake types never inside functions).
struct DummyBackend <: Plotting.AbstractPlottingBackend end
# A decoration the backend cannot draw.
struct FakeDecoration <: Plotting.AbstractDecoration end

# state (2 comps) stacked over control (1 comp), decorated — same shape as
# test_contract.jl so the two backends are compared on the same IR.
function _figure(; title=nothing)
    t = collect(range(0.0, 2.0, 51))
    px = Plotting.Panel(t, [(t .^ 2) ./ 2 t]; title="state", labels=["q", "v"])
    pu = Plotting.Panel(
        t,
        reshape([x < 1 ? 1.0 : -1.0 for x in t], :, 1);
        title="control",
        labels=["u"],
        style=(seriestype=:steppost,),
    )
    nx = Plotting.lower(
        px; layout=:split, vlines=[Plotting.VLine(0.0), Plotting.VLine(2.0)]
    )
    nu = Plotting.lower(
        pu; layout=:split, hlines=[[Plotting.HLine(-1.0), Plotting.HLine(1.0)]]
    )
    root = Plotting.Stacked(Plotting.AbstractLayoutNode[nx, nu])
    return Plotting.Figure(root; title=title)
end

# Two stacked cells whose decorations differ in number and colour: the first has none,
# the second has bounds and time lines, drawn in the colours of `Plotting.COLORS`.
function _uneven_figure()
    t = collect(range(0.0, 2.0, 51))
    pa = Plotting.Panel(t, reshape(t, :, 1); title="a", labels=["x"])
    pb = Plotting.Panel(t, reshape(2 .- t, :, 1); title="b", labels=["y"])
    na = Plotting.lower(pa; layout=:split)
    nb = Plotting.lower(
        pb;
        layout=:split,
        vlines=[Plotting.VLine(0.0; style=(color=Plotting.COLORS.time,))],
        hlines=[[
            Plotting.HLine(0.0; style=(color=Plotting.COLORS.bound,)),
            Plotting.HLine(2.0; style=(color=Plotting.COLORS.bound,)),
        ],],
    )
    return Plotting.Figure(Plotting.Stacked(Plotting.AbstractLayoutNode[na, nb]))
end

_axes(f) = [x for x in f.content if x isa Makie.Axis]
_n_axes(f) = length(_axes(f))
_n_legends(f) = count(x -> x isa Makie.Legend, f.content)
_n_labels(f) = count(x -> x isa Makie.Label, f.content)
_count_plots(axis, ::Type{T}) where {T} = count(p -> p isa T, axis.scene.plots)
# A Makie attribute may hold one value or a one-element vector of values.
_one(x) = x isa AbstractVector ? only(x) : x

function test_contract_makie()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "Plotting Makie backend contract" begin
        Test.@testset "a decoration the backend cannot draw -> NotImplemented" begin
            ax = Plotting.Axes(
                [Plotting.Series([0.0, 1.0], [0.0, 1.0])]; decorations=[FakeDecoration()]
            )
            fig = Plotting.Figure(Plotting.Leaf(ax))
            Test.@test_throws Exceptions.NotImplemented Plotting.render(
                Plotting.MakieBackend(), fig
            )
        end

        Test.@testset "MakieBackend is a registered backend type" begin
            Test.@test Plotting.MakieBackend <: Plotting.AbstractPlottingBackend
            Test.@test isdefined(Plotting, :MakieBackend)
        end

        Test.@testset "render produces a Makie.Figure with one axis per leaf" begin
            fig = _figure()
            f = Plotting.render(Plotting.MakieBackend(), fig)
            Test.@test f isa Makie.Figure
            Test.@test _n_axes(f) == Plotting.n_leaves(fig)   # 2 state + 1 control
        end

        Test.@testset "group / paired / grid layouts" begin
            t = collect(range(0.0, 1.0, 11))
            px = Plotting.Panel(t, [t 2t]; labels=["a", "b"])
            pu = Plotting.Panel(t, reshape(t, :, 1); labels=["u"])
            grid = Plotting.Grid(
                reshape(
                    Plotting.AbstractLayoutNode[
                        Plotting.lower(px; layout=:group), Plotting.lower(pu; layout=:group)
                    ],
                    1,
                    2,
                ),
            )
            Test.@test _n_axes(
                Plotting.render(Plotting.MakieBackend(), Plotting.Figure(grid))
            ) == 2
            paired = Plotting.Paired(
                Plotting.lower(px; layout=:split), Plotting.lower(px; layout=:split)
            )
            Test.@test _n_axes(
                Plotting.render(Plotting.MakieBackend(), Plotting.Figure(paired))
            ) == 4
        end

        Test.@testset "weighted rows map to Makie.Auto weights" begin
            t = collect(range(0.0, 1.0, 6))
            a = Plotting.lower(
                Plotting.Panel(t, reshape(t, :, 1); labels=["a"]); layout=:split
            )
            b = Plotting.lower(
                Plotting.Panel(t, reshape(t, :, 1); labels=["b"]); layout=:split
            )
            root = Plotting.VBox(Plotting.AbstractLayoutNode[a, b], [3.0, 1.0])
            f = Plotting.render(Plotting.MakieBackend(), Plotting.Figure(root))
            gl = only(Makie.GridLayoutBase.contents(f.layout[1, 1]; exact=true))
            Test.@test all(s -> s isa Makie.GridLayoutBase.Auto, gl.rowsizes)
            ratios = Float64[s.ratio for s in gl.rowsizes]   # Auto(trydetermine, ratio)
            Test.@test ratios[1] / ratios[2] ≈ 3.0
        end

        Test.@testset "figure size: heuristic and override" begin
            fig = _figure()
            f = Plotting.render(Plotting.MakieBackend(), fig)
            Test.@test size(f.scene) == Plotting.default_size(fig)
            t = collect(range(0.0, 1.0, 11))
            p = Plotting.Panel(t, [t 2t]; labels=["a", "b"])
            over = Plotting.Figure(Plotting.lower(p; layout=:split); size=(900, 400))
            Test.@test size(Plotting.render(Plotting.MakieBackend(), over).scene) ==
                (900, 400)
        end

        Test.@testset "figure title adds a spanning Label" begin
            Test.@test _n_labels(Plotting.render(Plotting.MakieBackend(), _figure())) == 0
            Test.@test _n_labels(
                Plotting.render(Plotting.MakieBackend(), _figure(; title="min-time"))
            ) == 1
        end

        Test.@testset "group layout draws a legend" begin
            t = collect(range(0.0, 1.0, 11))
            p = Plotting.Panel(t, [t 2t]; labels=["a", "b"])
            f = Plotting.render(
                Plotting.MakieBackend(), Plotting.Figure(Plotting.lower(p; layout=:group))
            )
            Test.@test _n_legends(f) == 1
        end

        Test.@testset "ylims guard pins a constant series" begin
            t = collect(range(0.0, 1.0, 11))
            p = Plotting.Panel(t, reshape(fill(2.0, length(t)), :, 1); labels=["c"])
            f = Plotting.render(
                Plotting.MakieBackend(), Plotting.Figure(Plotting.lower(p; layout=:split))
            )
            axis = first(x for x in f.content if x isa Makie.Axis)
            Test.@test axis.limits[][2] !== nothing            # y-range was pinned
        end

        Test.@testset "series style reaches the Lines plot" begin
            t = collect(range(0.0, 1.0, 11))
            s = Plotting.Series(t, t; style=(color=:red, linewidth=3, linestyle=:dash))
            ax = Plotting.Axes([s]; title="x")
            f = Plotting.render(Plotting.MakieBackend(), Plotting.Figure(Plotting.Leaf(ax)))
            line = first(
                pl for pl in first(x for x in f.content if x isa Makie.Axis).scene.plots if
                pl isa Makie.Lines
            )
            Test.@test line.linewidth[] == 3
            Test.@test line.linestyle[] !== nothing        # :dash expands to a dash pattern
        end

        Test.@testset "steppost and scatter series map to Stairs / Scatter" begin
            # the control panel of `_figure()` is `seriestype=:steppost`
            f = Plotting.render(Plotting.MakieBackend(), _figure())
            ctrl = _axes(f)[3]                              # 2 state cells, then control
            Test.@test _count_plots(ctrl, Makie.Stairs) == 1
            Test.@test _count_plots(ctrl, Makie.Lines) == 0
            t = collect(range(0.0, 1.0, 11))
            sc = Plotting.Series(t, t; style=(seriestype=:scatter,))
            g = Plotting.render(
                Plotting.MakieBackend(), Plotting.Figure(Plotting.Leaf(Plotting.Axes([sc])))
            )
            Test.@test _count_plots(_axes(g)[1], Makie.Scatter) == 1
        end

        Test.@testset "decorations are drawn as hlines / vlines" begin
            f = Plotting.render(Plotting.MakieBackend(), _figure())
            axs = _axes(f)
            # each state cell carries the two shared VLines
            Test.@test _count_plots(axs[1], Makie.VLines) == 2
            Test.@test _count_plots(axs[2], Makie.VLines) == 2
            # the control cell carries the two HLines
            Test.@test _count_plots(axs[3], Makie.HLines) == 2
        end

        Test.@testset "user kwargs: series vs axis attributes" begin
            fig = _figure()
            Test.@test Plotting.render(Plotting.MakieBackend(), fig; color=:green) isa
                Makie.Figure
            # an unknown kwarg is dropped, not an error
            Test.@test Plotting.render(
                Plotting.MakieBackend(), fig; color=3, bins=:auto
            ) isa Makie.Figure
            # series color and label reach the Lines plot
            g = Plotting.render(Plotting.MakieBackend(), fig; color=:red, label="sol")
            line = first(p for p in _axes(g)[1].scene.plots if p isa Makie.Lines)
            Test.@test line.color[] == Makie.to_color(:red)
            Test.@test line.label[] == "sol"
            # an axis attribute reaches every cell
            h = Plotting.render(Plotting.MakieBackend(), fig; ygridvisible=false)
            Test.@test all(ax -> ax.ygridvisible[] == false, _axes(h))
            # a user `label` on a legend-less :split figure turns the legend on
            Test.@test _n_legends(Plotting.render(Plotting.MakieBackend(), _figure())) == 0
            Test.@test _n_legends(
                Plotting.render(Plotting.MakieBackend(), _figure(); label="sol")
            ) >= 1
        end

        Test.@testset "user xlabel / title are honoured, ylabel warns (#569)" begin
            fig = _figure()
            plain = Plotting.render(Plotting.MakieBackend(), fig)
            f = Plotting.render(Plotting.MakieBackend(), fig; xlabel="s")
            for (a0, a) in zip(_axes(plain), _axes(f))
                Test.@test a.xlabel[] == (isempty(a0.xlabel[]) ? "" : "s")
            end
            Test.@test any(a -> a.xlabel[] == "s", _axes(f))
            # a user title becomes the overall title (one spanning Label)
            Test.@test _n_labels(
                Plotting.render(Plotting.MakieBackend(), fig; title="T")
            ) == 1
            # ylabel is ignored with a warning
            g = Test.@test_logs (:warn, r"`ylabel` is ignored") Plotting.render(
                Plotting.MakieBackend(), fig; ylabel="y"
            )
            Test.@test [a.ylabel[] for a in _axes(g)] == [a.ylabel[] for a in _axes(plain)]
            Test.@test_logs Plotting.render(
                Plotting.MakieBackend(), fig; xlabel="s", title="T"
            )
        end

        Test.@testset "render! overlay keeps axis count and targets by leaf order" begin
            fig = _figure()
            f = Plotting.render(Plotting.MakieBackend(), fig)
            n = _n_axes(f)
            nlines = _count_plots(_axes(f)[1], Makie.Lines)
            out = Plotting.render!(
                Plotting.MakieBackend(), f, _figure(); color=1, linestyle=:dash
            )
            Test.@test out === f
            Test.@test _n_axes(f) == n                       # no new axes
            Test.@test _count_plots(_axes(f)[1], Makie.Lines) == nlines + 1
        end

        Test.@testset "overlay: the k-th curve has the same colour in every axis (#657)" begin
            f = Plotting.render(Plotting.MakieBackend(), _uneven_figure())
            Plotting.render!(Plotting.MakieBackend(), f, _uneven_figure())
            data(ax) = [_one(p.color[]) for p in ax.scene.plots if p isa Makie.Lines]
            first_colours = [first(data(ax)) for ax in _axes(f)]
            second_colours = [last(data(ax)) for ax in _axes(f)]
            Test.@test allequal(first_colours)
            Test.@test allequal(second_colours)
            Test.@test first(first_colours) != first(second_colours)
        end

        Test.@testset "the decorations are not drawn in the colour of a curve (#657)" begin
            f = Plotting.render(Plotting.MakieBackend(), _uneven_figure())
            Plotting.render!(Plotting.MakieBackend(), f, _uneven_figure())
            ax = _axes(f)[2]
            bound = Makie.to_color(Plotting.COLORS.bound)
            hlines = [p for p in ax.scene.plots if p isa Makie.HLines]
            Test.@test length(hlines) == 2 * 2             # two bounds, drawn by two figures
            Test.@test all(p -> Makie.to_color(_one(p.color[])) == bound, hlines)
            curves = [
                Makie.to_color(_one(p.color[])) for p in ax.scene.plots if p isa Makie.Lines
            ]
            Test.@test bound ∉ curves
        end

        Test.@testset "a concrete colour role is the same colour whatever the backend palette (#657)" begin
            # the bound colour is an explicit colour, not a cycled index
            Test.@test !(Plotting.COLORS.bound isa Integer)
            Test.@test Makie.to_color(Plotting.COLORS.bound) isa Makie.Colors.Colorant
        end

        Test.@testset "render! warns that label keywords are ignored (#569)" begin
            f = Plotting.render(Plotting.MakieBackend(), _figure())
            before = [a.xlabel[] for a in _axes(f)]
            Test.@test_logs (:warn, r"`xlabel`, `ylabel` are ignored by `render!`") Plotting.render!(
                Plotting.MakieBackend(), f, _figure(); xlabel="s", ylabel="y"
            )
            Test.@test [a.xlabel[] for a in _axes(f)] == before
            Test.@test_logs Plotting.render!(Plotting.MakieBackend(), f, _figure(); color=1)
        end

        Test.@testset "render! fills an empty figure as if by render" begin
            f = Makie.Figure()
            Plotting.render!(Plotting.MakieBackend(), f, _figure())
            Test.@test _n_axes(f) == Plotting.n_leaves(_figure())
        end

        Test.@testset "annotations are drawn as text that follows the axis limits" begin
            t = collect(range(0.0, 2.0, 21))
            texts = [
                Plotting.Annotation(0.5, "bang"),
                Plotting.Annotation(
                    1.5,
                    "singular";
                    y=0.25,
                    style=(fontsize=16, color=:red, halign=:left, valign=:top),
                ),
            ]
            p = Plotting.Panel(t, [t 2t]; labels=["a", "b"])
            node = Plotting.lower(p; layout=:split, annotations=texts)
            f = Plotting.render(Plotting.MakieBackend(), Plotting.Figure(node))
            axs = _axes(f)
            Test.@test _count_plots(axs[1], Makie.Text) == 2
            Test.@test _count_plots(axs[2], Makie.Text) == 0   # top cell only
            tps = [pl for pl in axs[1].scene.plots if pl isa Makie.Text]
            # automatic limits: room above the data (in [0, 2]) for the texts
            top = axs[1].finallimits[].origin[2] + axs[1].finallimits[].widths[2]
            Test.@test top ≥ 2.0 + 0.2 * 2.0 - 1e-6
            Test.@test _count_plots(axs[2], Makie.Text) == 0
            Makie.ylims!(axs[1], -1.0, 3.0)
            Makie.reset_limits!(axs[1])
            pos1 = tps[1][1][]
            pos2 = tps[2][1][]
            pos1 = pos1 isa AbstractVector ? pos1[1] : pos1
            pos2 = pos2 isa AbstractVector ? pos2[1] : pos2
            Test.@test pos1[1] ≈ 0.5
            Test.@test pos1[2] ≈ -1.0 + 0.92 * 4.0 atol = 1e-5
            Test.@test pos2[1] ≈ 1.5
            Test.@test pos2[2] ≈ -1.0 + 0.25 * 4.0 atol = 1e-5
            # the text follows a change of the limits
            Makie.ylims!(axs[1], 0.0, 10.0)
            Makie.reset_limits!(axs[1])
            p1 = tps[1][1][]
            p1 = p1 isa AbstractVector ? p1[1] : p1
            Test.@test p1[2] ≈ 9.2 atol = 1e-4
            # style: text, default and explicit attributes
            Test.@test _one(tps[1].text[]) == "bang"
            Test.@test tps[1].fontsize[] == Plotting._ANNOTATION_FONT_SIZE
            Test.@test tps[1].align[] == (:center, :center)
            Test.@test _one(tps[2].text[]) == "singular"
            Test.@test tps[2].fontsize[] == 16
            Test.@test tps[2].align[] == (:left, :top)
            Test.@test tps[2].color[] == Makie.to_color(:red)
            # the texts do not take part in auto-limits
            Test.@test tps[1].yautolimits[] == false
            # render! overlay adds them to the target axis
            Plotting.render!(Plotting.MakieBackend(), f, Plotting.Figure(node))
            Test.@test _count_plots(axs[1], Makie.Text) == 4
            # no annotation: no text
            g = Plotting.render(Plotting.MakieBackend(), _figure())
            Test.@test all(ax -> _count_plots(ax, Makie.Text) == 0, _axes(g))
        end

        Test.@testset "render! refits the y-limits to the overlaid data (#686)" begin
            t = collect(range(0.0, 1.0, 21))
            cell(y; kw...) = Plotting.Figure(
                Plotting.lower(
                    Plotting.Panel(t, reshape(y, :, 1); labels=["y"]);
                    layout=:split,
                    kw...,
                ),
            )
            flat = fill(1.0, length(t))
            big = 22 .* sin.(2π .* t)
            yrange(f) = (
                r=first(x for x in f.content if x isa Makie.Axis).finallimits[];
                (r.origin[2], r.origin[2] + r.widths[2])
            )
            f = Plotting.render(Plotting.MakieBackend(), cell(flat))
            Plotting.render!(Plotting.MakieBackend(), f, cell(big))
            lo, hi = yrange(f)
            Test.@test lo ≤ minimum(big) && hi ≥ maximum(big)
            # two constants: still guarded
            f = Plotting.render(Plotting.MakieBackend(), cell(flat))
            Plotting.render!(Plotting.MakieBackend(), f, cell(flat))
            lo, hi = yrange(f)
            Test.@test lo < 1.0 < hi
            # annotations: headroom re-applied over the union
            ann = [Plotting.Annotation(0.5, "bang")]
            f = Plotting.render(Plotting.MakieBackend(), cell(flat; annotations=ann))
            Plotting.render!(Plotting.MakieBackend(), f, cell(big))
            lo, hi = yrange(f)
            Test.@test lo ≤ minimum(big)
            Test.@test hi ≥ maximum(big) + 0.2 * (maximum(big) - minimum(big)) - 1e-6
            # `ylims` given by the user keeps winning
            f = Plotting.render(Plotting.MakieBackend(), cell(flat); ylims=(0.0, 2.0))
            Plotting.render!(Plotting.MakieBackend(), f, cell(big))
            Test.@test yrange(f)[2] ≈ 2.0 atol = 1e-6
        end

        Test.@testset "unknown backend still errors (guards the fallback refactor)" begin
            Test.@test_throws Exceptions.ExtensionError Plotting.render(
                DummyBackend(), _figure()
            )
            Test.@test_throws Exceptions.ExtensionError Plotting.render!(
                DummyBackend(), nothing, _figure()
            )
        end
    end
    return nothing
end

end # module TestPlottingContractMakie

test_contract_makie() = TestPlottingContractMakie.test_contract_makie()
