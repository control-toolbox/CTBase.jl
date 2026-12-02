module TestExtensionStubs

using Test: Test
using CTBase: DevTools
using CTBase: Exceptions

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# Fake tag types for extension stub testing (testing-creation.md §6).
# These subtype the abstract tags but are unknown to any extension,
# so the stubs always throw ExtensionError regardless of which extensions are loaded.
struct FakeDocumenterReferenceTag <: DevTools.AbstractDocumenterReferenceTag end
struct FakeDocumenterProgressTag <: DevTools.AbstractDocumenterProgressTag end
struct FakeCoveragePostprocessingTag <: DevTools.AbstractCoveragePostprocessingTag end
struct FakeTestRunnerTag <: DevTools.AbstractTestRunnerTag end
struct FakeExtensionsQualityTag <: DevTools.AbstractExtensionsQualityTag end

function test_extension_stubs()
    Test.@testset verbose = VERBOSE showtiming = SHOWTIMING "Extension Function Error Handling" begin
        # Test automatic_reference_documentation error
        Test.@testset "automatic_reference_documentation" begin
            Test.@test_throws Exceptions.ExtensionError DevTools.automatic_reference_documentation(
                FakeDocumenterReferenceTag()
            )
        end

        # Test track_documentation_build error
        Test.@testset "track_documentation_build" begin
            Test.@test_throws Exceptions.ExtensionError DevTools.track_documentation_build(
                FakeDocumenterProgressTag()
            )
        end

        # Test postprocess_coverage error
        Test.@testset "postprocess_coverage" begin
            Test.@test_throws Exceptions.ExtensionError DevTools.postprocess_coverage(
                FakeCoveragePostprocessingTag()
            )
        end

        # Test run_tests error
        Test.@testset "run_tests" begin
            Test.@test_throws Exceptions.ExtensionError DevTools.run_tests(
                FakeTestRunnerTag()
            )
        end

        # Test test_extensions_quality error
        Test.@testset "test_extensions_quality" begin
            Test.@test_throws Exceptions.ExtensionError DevTools.test_extensions_quality(
                FakeExtensionsQualityTag(), Test
            )
        end
    end

    return nothing
end

end # module

# Export to outer scope for TestRunner
test_extension_stubs() = TestExtensionStubs.test_extension_stubs()
