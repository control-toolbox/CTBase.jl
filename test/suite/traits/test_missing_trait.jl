module TestMissingTrait

using Test: Test
using CTBase: Exceptions, Traits

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

struct FakeWithoutTrait end

# function called => function named in the message
const CALLED = (
    :is_autonomous => :is_autonomous,
    :is_nonautonomous => :is_nonautonomous,
    :time_dependence => :time_dependence,
    :is_variable => :is_variable,
    :is_nonvariable => :is_nonvariable,
    :has_variable => :is_variable, # `has_variable` calls it
    :variable_dependence => :variable_dependence,
    :is_control_free => :is_control_free,
    :has_control => :has_control,
    :control_dependence => :control_dependence,
    :is_inplace => :is_inplace,
    :is_outofplace => :is_outofplace,
    :mutability => :mutability,
)

# The same calls, run by the interpreter.
module Interpreted
    Base.Experimental.@compiler_options compile = min optimize = 0 infer = false
    call(f, obj) = f(obj)
end

function message(call, f, obj)
    try
        call(f, obj)
    catch e
        e isa Exceptions.IncorrectArgument && return e.msg
        rethrow()
    end
    return "no error"
end

"""
Tests for the name of the function in the error thrown when a trait is asked of an object
that does not have it. It is read in the stack trace, by a code that `juliac --trim` compiles.
"""
function test_missing_trait()
    Test.@testset "Missing trait: function named" verbose = VERBOSE showtiming = SHOWTIMING begin
        obj = FakeWithoutTrait()
        Test.@testset "$called" for (called, named) in CALLED
            f = getfield(Traits, called)
            for call in ((f, x) -> f(x), Interpreted.call)
                Test.@test startswith(message(call, f, obj), "Cannot call $named on object")
            end
        end

        Test.@testset "type of the name" begin
            Test.@test Test.@inferred(Traits._caller_function_name()) isa Symbol
        end
    end
end

end # module

test_missing_trait() = TestMissingTrait.test_missing_trait()
