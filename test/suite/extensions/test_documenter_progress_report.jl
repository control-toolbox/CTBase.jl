module TestDocumenterProgressReport

using Test: Test
using CTBase: CTBase
using Documenter: Documenter

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

const DP = Base.get_extension(CTBase, :DocumenterProgress)

function _rec(name, seconds, compile=0.0, draft=false)
    return DP._PageRecord(name, seconds, compile, draft)
end
_cfg(; kwargs...) = DP._build_config(NamedTuple(kwargs))
function _lines(records; elapsed=sum(r.seconds for r in records; init=0.0), kwargs...)
    cfg = _cfg(; kwargs...)
    return DP._render(DP._summarize(records, cfg, elapsed), cfg)
end

# Ten similar heavy pages among 48 light ones.
function _ten_similar()
    return vcat(
        [_rec("heavy/p$(i).md", 10.0) for i in 1:10],
        [_rec("light/q$(i).md", 0.1) for i in 1:48],
    )
end

function test_documenter_progress_report()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "DocumenterProgress report" begin
        Test.@testset "Median" begin
            Test.@test DP._median(Float64[]) == 0.0
            Test.@test DP._median([3.0]) == 3.0
            Test.@test DP._median([4.0, 1.0, 2.0]) == 2.0
            Test.@test DP._median([4.0, 1.0, 2.0, 3.0]) == 2.5
        end

        Test.@testset "Pages needed for a share of the time" begin
            s = [10.0, 10.0, 10.0, 10.0, 1.0, 1.0]
            Test.@test DP._pages_for_share(s, 0.5) == 3
            Test.@test DP._pages_for_share(s, 0.9) == 4
            Test.@test DP._pages_for_share(s, 1.0) == 6
            Test.@test DP._pages_for_share([0.0, 0.0], 0.5) == 0
            Test.@test DP._pages_for_share(Float64[], 0.5) == 0
            # Equal times: the share is reached exactly, with no rounding surprise.
            Test.@test DP._pages_for_share(fill(0.1, 10), 0.5) == 5
        end

        Test.@testset "Ten similar pages are all reported together" begin
            s = DP._summarize(_ten_similar(), _cfg(), 105.0)
            Test.@test s.n == 58
            Test.@test [k for (_, k) in s.levels] == [6, 9, 10]
            Test.@test s.critical_count == 6
            Test.@test length(s.critical) == 6
            Test.@test all(r -> startswith(r.name, "heavy/"), s.critical)
            Test.@test !s.flat
            Test.@test s.skewed
            Test.@test s.light_count == 48
            Test.@test isapprox(s.light_share, 4.8 / 104.8)
            head, lines = DP._render(s, _cfg())
            Test.@test occursin("58 pages in 1 min 45 s", head)
            Test.@test occursin("(skewed)", head)
            Test.@test any(
                l -> occursin(
                    "50% of the time in 6 pages (10%), 80% in 9 pages (16%), 90% in 10 pages (17%)",
                    l,
                ),
                lines,
            )
            Test.@test any(l -> occursin("distribution: concentrated", l), lines)
            Test.@test any(
                l -> occursin("light: 48 pages under 2.0 s = 4.6% of the time", l), lines
            )
        end

        Test.@testset "One dominant page" begin
            recs = vcat([_rec("big.md", 100.0, 60.0)], [_rec("s$(i).md", 1.0) for i in 1:9])
            head, lines = _lines(recs)
            Test.@test any(l -> occursin("50% of the time in 1 page (10%)", l), lines)
            Test.@test any(
                l ->
                    occursin("critical", l) &&
                    occursin("big.md 1 min 40 s (60% compile)", l),
                lines,
            )
            Test.@test any(l -> occursin("compile: 55% of the total time", l), lines)
        end

        Test.@testset "Flat distribution" begin
            recs = [_rec("p$(i).md", 5.0) for i in 1:20]
            s = DP._summarize(recs, _cfg(), 100.0)
            Test.@test s.critical_count == 10
            Test.@test s.flat
            Test.@test !s.skewed
            _, lines = DP._render(s, _cfg())
            Test.@test any(l -> occursin("distribution: flat, no dominant page", l), lines)
            Test.@test !DP._summarize(recs, _cfg(flat_threshold=0.6), 100.0).flat
        end

        Test.@testset "A single critical page is never flat, even on a small site" begin
            # Before the fix, k / n > flat_threshold called these flat (1/2, 1/3 > 0.25).
            for recs in (
                [_rec("a.md", 99.0), _rec("b.md", 1.0)],
                [_rec("a.md", 90.0), _rec("b.md", 5.0), _rec("c.md", 5.0)],
                [
                    _rec("a.md", 60.0),
                    _rec("b.md", 20.0),
                    _rec("c.md", 10.0),
                    _rec("d.md", 10.0),
                ],
            )
                s = DP._summarize(recs, _cfg(), 100.0)
                Test.@test s.critical_count == 1
                Test.@test !s.flat
                _, lines = DP._render(s, _cfg())
                Test.@test any(l -> occursin("distribution: concentrated", l), lines)
            end
            # Two equal pages: the critical set holds one of them, still not flat.
            Test.@test !DP._summarize([_rec("a.md", 1.0), _rec("b.md", 1.0)], _cfg(), 2.0).flat
            # Four equal pages: two are needed for half the time, 2/4 > 0.25 is flat.
            Test.@test DP._summarize([_rec("p$(i).md", 1.0) for i in 1:4], _cfg(), 4.0).flat
        end

        Test.@testset "Critical list is capped" begin
            recs = [_rec("p$(i).md", 10.0) for i in 1:10]
            s = DP._summarize(recs, _cfg(critical_share=0.9, max_critical=3), 100.0)
            Test.@test s.critical_count == 9
            Test.@test length(s.critical) == 3
            _, lines = DP._render(s, _cfg(critical_share=0.9, max_critical=3))
            Test.@test any(l -> occursin("… +6", l), lines)
            # Ties are broken by name, so the report is reproducible.
            Test.@test [r.name for r in s.critical] == ["p1.md", "p10.md", "p2.md"]
        end

        Test.@testset "Options switch parts of the report" begin
            recs = vcat(
                [_rec("a/x.md", 8.0, 4.0)], [_rec("b/y.md", 2.0), _rec("z.md", 0.5)]
            )
            _, lines = _lines(recs; show_compile=false)
            Test.@test !any(l -> occursin("compile", l), lines)
            _, lines = _lines(recs; show_sections=true)
            sec = only(filter(l -> startswith(l, "sections:"), lines))
            Test.@test occursin("a 8.0 s (76%), b 2.0 s (19%), (root) 0.5 s (5%)", sec)
            _, lines = _lines(recs)
            Test.@test !any(l -> startswith(l, "sections:"), lines)
            _, lines = _lines(recs; light_threshold=1)
            Test.@test any(l -> occursin("light: 1 page under 1.0 s", l), lines)
        end

        Test.@testset "Degenerate inputs do not fail" begin
            head, lines = _lines(DP._PageRecord[]; elapsed=1.5)
            Test.@test head == "0 pages in 1.5 s"
            Test.@test isempty(lines)
            head, lines = _lines([_rec("only.md", 0.0)])
            Test.@test occursin("1 page in", head)
            Test.@test isempty(lines)
            head, lines = _lines([_rec("only.md", 3.0, 9.0)])
            Test.@test any(l -> occursin("only.md 3.0 s (100% compile)", l), lines)
            # No verdict on the distribution of a one-page site.
            Test.@test !any(l -> startswith(l, "distribution:"), lines)
        end

        Test.@testset "TSV output" begin
            path = joinpath(mktempdir(), "sub", "times.tsv")
            DP._write_tsv(path, [_rec("a.md", 1.23456, 0.5), _rec("b.md", 2.0, 0.0, true)])
            rows = readlines(path)
            Test.@test rows[1] == "page\tseconds\tcompile_seconds\tdraft"
            Test.@test rows[2] == "a.md\t1.235\t0.5\tfalse"
            Test.@test rows[3] == "b.md\t2.0\t0.0\ttrue"
        end
    end

    return nothing
end

end # module

# Export to outer scope for TestRunner
function test_documenter_progress_report()
    return TestDocumenterProgressReport.test_documenter_progress_report()
end
