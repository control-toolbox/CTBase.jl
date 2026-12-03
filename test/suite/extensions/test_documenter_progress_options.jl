module TestDocumenterProgressOptions

using Test: Test
using CTBase: CTBase
using CTBase: DevTools
using CTBase: Exceptions
using Documenter: Documenter

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

const DocumenterProgress = Base.get_extension(CTBase, :DocumenterProgress)

function test_documenter_progress_options()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "DocumenterProgress options" begin
        Test.@testset "Extension is loaded" begin
            Test.@test DocumenterProgress isa Module
        end

        Test.@testset "Defaults" begin
            c = DocumenterProgress._build_config((;))
            Test.@test c.enabled
            Test.@test c.io === nothing
            Test.@test c.show_page_lines
            Test.@test c.pareto_levels == [0.5, 0.8, 0.9]
            Test.@test c.critical_share == 0.5
            Test.@test c.max_critical == 12
            Test.@test c.flat_threshold == 0.25
            Test.@test c.light_threshold == 2.0
            Test.@test c.show_compile
            Test.@test !c.show_sections
            Test.@test c.tsv_path === nothing
        end

        Test.@testset "Custom values are normalised" begin
            c = DocumenterProgress._build_config((
                critical_share=1,
                light_threshold=3,
                pareto_levels=[0.25, 1],
                tsv_path=SubString("a.tsv", 1),
                io=IOBuffer(),
            ))
            Test.@test c.critical_share === 1.0
            Test.@test c.light_threshold === 3.0
            Test.@test c.pareto_levels == [0.25, 1.0]
            Test.@test c.tsv_path isa String
            Test.@test isabspath(c.tsv_path)
            Test.@test c.io isa IOBuffer
        end

        Test.@testset "Invalid values" begin
            bad = [
                (critical_share=0,),
                (critical_share=1.5,),
                (flat_threshold=0,),
                (light_threshold=-1,),
                (light_threshold=Inf,),
                (light_threshold=NaN,),
                (max_critical=0,),
                (max_critical="x",),
                (enabled=1,),
                (pareto_levels=(),),
                (pareto_levels=(0.8, 0.5),),
                (pareto_levels=(0.5, 0.5),),
                (pareto_levels=(0.5, 1.2),),
                (pareto_levels=("a",),),
            ]
            for kw in bad
                Test.@test_throws Exceptions.IncorrectArgument DocumenterProgress._build_config(
                    kw
                )
            end
        end

        Test.@testset "Relative tsv_path is resolved against the current directory" begin
            dir = realpath(mktempdir())  # `pwd()` resolves symlinks (macOS /var)
            c = cd(() -> DocumenterProgress._build_config((tsv_path="sub/times.tsv",)), dir)
            Test.@test c.tsv_path == joinpath(dir, "sub", "times.tsv")
            Test.@test DocumenterProgress._build_config((tsv_path=nothing,)).tsv_path ===
                nothing
        end

        Test.@testset "Unknown option" begin
            Test.@test_throws Exceptions.IncorrectArgument DocumenterProgress._build_config((
                critical_shere=0.5,
            ))
        end

        Test.@testset "Public entry point stores the configuration" begin
            DocumenterProgress.reset_config!()
            Test.@test DocumenterProgress.CONFIG[] === nothing
            Test.@test DevTools.track_documentation_build(; critical_share=0.7) === nothing
            Test.@test DocumenterProgress.CONFIG[].critical_share == 0.7
            Test.@test_throws Exceptions.IncorrectArgument DevTools.track_documentation_build(;
                nope=1
            )
            DocumenterProgress.reset_config!()
            Test.@test DocumenterProgress.CONFIG[] === nothing
        end
    end

    return nothing
end

end # module

# Export to outer scope for TestRunner
function test_documenter_progress_options()
    return TestDocumenterProgressOptions.test_documenter_progress_options()
end
