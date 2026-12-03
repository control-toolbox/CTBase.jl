module TestDocumenterProgressStages

using Test: Test
using CTBase: CTBase
using CTBase: DevTools
using Documenter: Documenter
using Logging: Logging

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

const DocumenterProgress = Base.get_extension(CTBase, :DocumenterProgress)

# An output stream that counts its flushes, to check that progress lines are not left
# in a buffer (Julia buffers `stderr` when redirected, as on a CI runner).
mutable struct FlushCounter <: IO
    buf::IOBuffer
    flushes::Int
end
FlushCounter() = FlushCounter(IOBuffer(), 0)
Base.unsafe_write(f::FlushCounter, p::Ptr{UInt8}, n::UInt) = unsafe_write(f.buf, p, n)
Base.flush(f::FlushCounter) = (f.flushes += 1; nothing)

# A small real site: two executed pages, one page forced to draft, and the index.
function _build_site(; kwargs...)
    root = mktempdir()
    src = mkpath(joinpath(root, "src"))
    write(joinpath(src, "index.md"), "# Index\n")
    write(joinpath(src, "a.md"), "# A\n```@example\nsleep(0.05)\n```\n")
    write(joinpath(src, "b.md"), "# B\n```@example\nx = 1 + 1\n```\n")
    write(
        joinpath(src, "c.md"),
        "```@meta\nDraft = true\n```\n# C\n```@example\nsleep(5)\n```\n",
    )
    Logging.with_logger(Logging.NullLogger()) do
        return Documenter.makedocs(;
            root=root,
            sitename="progress-test",
            remotes=nothing,
            doctest=false,
            format=Documenter.HTML(; edit_link=nothing, repolink="https://example.org"),
            pages=["index.md", "a.md", "b.md", "c.md"],
            kwargs...,
        )
    end
    return nothing
end

function test_documenter_progress_stages()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "DocumenterProgress stages" begin
        Test.@testset "Coexists with DocumenterReference" begin
            Test.@test Base.get_extension(CTBase, :DocumenterReference) isa Module
            Test.@test DocumenterProgress isa Module
        end

        Test.@testset "Inert unless configured" begin
            DocumenterProgress.reset_config!()
            DocumenterProgress.RUN[] = nothing
            _build_site()
            Test.@test DocumenterProgress.RUN[] === nothing
        end

        Test.@testset "Disabled by `enabled=false`" begin
            DevTools.track_documentation_build(; enabled=false, io=IOBuffer())
            DocumenterProgress.RUN[] = nothing
            _build_site()
            Test.@test DocumenterProgress.RUN[] === nothing
            DocumenterProgress.reset_config!()
        end

        Test.@testset "One record and two lines per page" begin
            buf = IOBuffer()
            DevTools.track_documentation_build(; io=buf)
            _build_site()
            DocumenterProgress.reset_config!()
            run = DocumenterProgress.RUN[]
            Test.@test run isa DocumenterProgress._Run
            names = [r.name for r in run.records]
            Test.@test sort(names) == ["a.md", "b.md", "c.md", "index.md"]
            Test.@test run.total == 4
            Test.@test run.index == 4
            by = Dict(r.name => r for r in run.records)
            Test.@test by["a.md"].seconds >= 0.05
            Test.@test by["c.md"].draft
            Test.@test by["c.md"].seconds < 5
            Test.@test !by["a.md"].draft
            Test.@test all(r -> 0 <= r.compile_seconds, run.records)
            out = String(take!(buf))
            Test.@test count("→", out) == 4
            Test.@test count("✓", out) == 4
            Test.@test occursin("[1/4]", out) && occursin("[4/4]", out)
            Test.@test occursin("[draft]", out)
            Test.@test occursin("global draft mode: off", out)
            Test.@test occursin("4 pages in", out)
        end

        Test.@testset "Every line is flushed as soon as it is printed" begin
            fc = FlushCounter()
            DevTools.track_documentation_build(; io=fc)
            _build_site()
            DocumenterProgress.reset_config!()
            out = String(take!(fc.buf))
            # header + 2 lines for each of the 4 pages, then the footer lines
            n_lines = count('\n', out)
            Test.@test n_lines >= 10
            Test.@test fc.flushes >= 10
        end

        Test.@testset "show_page_lines=false keeps only the header and the footer" begin
            buf = IOBuffer()
            DevTools.track_documentation_build(; io=buf, show_page_lines=false)
            _build_site()
            DocumenterProgress.reset_config!()
            out = String(take!(buf))
            Test.@test !occursin("→", out)
            Test.@test !occursin("✓", out)
            Test.@test occursin("4 pages in", out)
        end

        Test.@testset "A relative `tsv_path` is taken from the caller's directory" begin
            # `makedocs` changes the current directory to the docs root while it runs.
            caller = realpath(mktempdir())  # `pwd()` resolves symlinks (macOS /var)
            buf = IOBuffer()
            cd(caller) do
                DevTools.track_documentation_build(; io=buf, tsv_path="times.tsv")
            end
            _build_site()
            DocumenterProgress.reset_config!()
            path = joinpath(caller, "times.tsv")
            Test.@test isfile(path)
            Test.@test length(readlines(path)) == 5
            Test.@test occursin("page times written to $(path)", String(take!(buf)))
        end

        Test.@testset "Silent with `doctest = :only`" begin
            buf = IOBuffer()
            DevTools.track_documentation_build(; io=buf)
            _build_site()
            Test.@test DocumenterProgress.RUN[] isa DocumenterProgress._Run
            take!(buf)
            # No page is expanded: the previous run must not be reported again.
            _build_site(; doctest=:only)
            DocumenterProgress.reset_config!()
            Test.@test DocumenterProgress.RUN[] === nothing
            Test.@test isempty(String(take!(buf)))
        end

        Test.@testset "Global draft mode is announced" begin
            buf = IOBuffer()
            DevTools.track_documentation_build(; io=buf)
            _build_site(; draft=true)
            DocumenterProgress.reset_config!()
            Test.@test occursin("global draft mode: on", String(take!(buf)))
        end

        Test.@testset "Duration formatting" begin
            Test.@test DocumenterProgress._fmt_duration(0.04) == "0.0 s"
            Test.@test DocumenterProgress._fmt_duration(35.24) == "35.2 s"
            Test.@test DocumenterProgress._fmt_duration(145) == "2 min 25 s"
            # Rounded before the comparison: never "60.0 s".
            Test.@test DocumenterProgress._fmt_duration(59.94) == "59.9 s"
            Test.@test DocumenterProgress._fmt_duration(59.97) == "1 min 0 s"
            Test.@test DocumenterProgress._fmt_duration(60) == "1 min 0 s"
        end
    end

    return nothing
end

end # module

# Export to outer scope for TestRunner
function test_documenter_progress_stages()
    return TestDocumenterProgressStages.test_documenter_progress_stages()
end
