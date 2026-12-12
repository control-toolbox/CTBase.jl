module TestTimeDependence

using Test: Test
using CTBase: Exceptions
using CTBase: Traits

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# ==============================================================================
# Fake types for contract testing
# ==============================================================================

"""
Fake type for testing time-dependence trait pattern.
Implements both required methods: has_time_dependence_trait and time_dependence.
"""
struct FakeAutonomous end

Traits.has_time_dependence_trait(::FakeAutonomous; kwargs...) = true
Traits.time_dependence(::FakeAutonomous) = Traits.Autonomous

"""
Fake type for testing time-dependence trait pattern with NonAutonomous.
"""
struct FakeNonAutonomous end

Traits.has_time_dependence_trait(::FakeNonAutonomous) = true
Traits.time_dependence(::FakeNonAutonomous) = Traits.NonAutonomous

function test_time_dependence()
    Test.@testset "Time Dependence Trait Tests" verbose = VERBOSE showtiming = SHOWTIMING begin

        # ====================================================================
        # UNIT TESTS - Trait Types
        # ====================================================================

        Test.@testset "UNIT TESTS - Trait Types" begin
            Test.@testset "TimeDependence abstract type" begin
                Test.@test isdefined(Traits, :TimeDependence)
                Test.@test Traits.Autonomous <: Traits.TimeDependence
                Test.@test Traits.NonAutonomous <: Traits.TimeDependence
            end

            Test.@testset "The tags are concrete, and are values too" begin
                Test.@test isconcretetype(Traits.Autonomous)
                Test.@test isconcretetype(Traits.NonAutonomous)
                Test.@test Traits.time_dependence(Traits.Autonomous()) === Traits.Autonomous
                Test.@test Traits.has_time_dependence_trait(Traits.NonAutonomous())
                Test.@test Traits.is_autonomous(Traits.Autonomous())
                Test.@test !Traits.is_autonomous(Traits.NonAutonomous())
                Test.@test Traits.is_nonautonomous(Traits.NonAutonomous())
                Test.@test !Traits.is_nonautonomous(Traits.Autonomous())
                Test.@test Test.@inferred(Traits.is_autonomous(Traits.Autonomous()))
            end

            Test.@testset "All time-dependence traits subtype AbstractTrait" begin
                Test.@test Traits.TimeDependence <: Traits.AbstractTrait
                Test.@test Traits.Autonomous <: Traits.AbstractTrait
                Test.@test Traits.NonAutonomous <: Traits.AbstractTrait
            end
        end

        # ====================================================================
        # ERROR TESTS - Fallback Methods
        # ====================================================================

        Test.@testset "ERROR TESTS - Fallback Methods" begin
            Test.@testset "has_time_dependence_trait throws IncorrectArgument" begin
                obj = "not a trait object"
                Test.@test_throws Exceptions.IncorrectArgument Traits.has_time_dependence_trait(
                    obj
                )
            end

            Test.@testset "time_dependence throws IncorrectArgument" begin
                obj = "not a trait object"
                Test.@test_throws Exceptions.IncorrectArgument Traits.time_dependence(obj)
            end
        end

        # ====================================================================
        # UNIT TESTS - Join
        # ====================================================================

        Test.@testset "UNIT TESTS - join_time_dependence" begin
            A, N = Traits.Autonomous, Traits.NonAutonomous
            Test.@testset "one argument is returned as is" begin
                Test.@test Traits.join_time_dependence(A) === A
                Test.@test Traits.join_time_dependence(N) === N
            end
            Test.@testset "two arguments: Autonomous only if both are" begin
                Test.@test Traits.join_time_dependence(A, A) === A
                Test.@test Traits.join_time_dependence(A, N) === N
                Test.@test Traits.join_time_dependence(N, A) === N
                Test.@test Traits.join_time_dependence(N, N) === N
            end
            Test.@testset "three or more arguments" begin
                Test.@test Traits.join_time_dependence(A, A, A) === A
                Test.@test Traits.join_time_dependence(A, A, N) === N
                Test.@test Traits.join_time_dependence(N, A, A) === N
                Test.@test Traits.join_time_dependence(A, A, A, A) === A
                Test.@test Traits.join_time_dependence(A, A, A, N) === N
            end
            Test.@testset "type-stable (folded to a constant)" begin
                Test.@test Test.@inferred(Traits.join_time_dependence(A, A)) === A
                Test.@test Test.@inferred(Traits.join_time_dependence(A, N)) === N
                Test.@test Test.@inferred(Traits.join_time_dependence(A, A, A, A)) === A
                Test.@test Test.@inferred(Traits.join_time_dependence(A, A, N, A)) === N
            end
        end

        Test.@testset "ERROR TESTS - join_time_dependence" begin
            Test.@testset "a value of another trait family is rejected" begin
                Test.@test_throws MethodError Traits.join_time_dependence(Traits.Fixed)
                Test.@test_throws MethodError Traits.join_time_dependence(
                    Traits.Autonomous, Traits.Fixed
                )
            end
            Test.@testset "at least one argument" begin
                Test.@test_throws MethodError Traits.join_time_dependence()
            end
        end

        # ====================================================================
        # CONTRACT TESTS - Time-Dependence Trait Pattern
        # ====================================================================

        Test.@testset "CONTRACT TESTS - Time-Dependence Trait Pattern" begin
            Test.@testset "FakeAutonomous trait implementation" begin
                obj = FakeAutonomous()
                Test.@test Traits.has_time_dependence_trait(obj) === true
                Test.@test Traits.time_dependence(obj) === Traits.Autonomous
                Test.@test Traits.is_autonomous(obj) === true
                Test.@test Traits.is_nonautonomous(obj) === false
            end

            Test.@testset "FakeNonAutonomous trait implementation" begin
                obj = FakeNonAutonomous()
                Test.@test Traits.has_time_dependence_trait(obj) === true
                Test.@test Traits.time_dependence(obj) === Traits.NonAutonomous
                Test.@test Traits.is_autonomous(obj) === false
                Test.@test Traits.is_nonautonomous(obj) === true
            end
        end

        # ====================================================================
        # Exports Verification
        # ====================================================================

        Test.@testset "Exports Verification" begin
            Test.@testset "Exported time-dependence trait functions" begin
                for sym in
                    (:has_time_dependence_trait, :time_dependence, :join_time_dependence)
                    Test.@test isdefined(Traits, sym)
                end
            end
        end
    end
end

end # module

test_time_dependence() = TestTimeDependence.test_time_dependence()
