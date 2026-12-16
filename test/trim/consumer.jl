# What a program compiled with `juliac --trim=safe` can do with CTBase: print the exceptions
# and the issues, read the traits, and meet the error of a missing trait.
#
# The workflow `Trim` compiles this file, runs it, and compares its text with the one of `julia`. It is
# a correct program under `julia` too:
#   julia --project test/trim/consumer.jl
#
# Two habits of compiled programs: everything is printed on `Core.stdout`, whose type the
# compiler knows, and a caught exception is told apart by `isa` before it is displayed.

using CTBase: CTBase

const Exceptions = CTBase.Exceptions
const Traits = CTBase.Traits
const Data = CTBase.Data

# ---------------------------------------------------------------------------------------
# The seven exceptions, with all their optional fields, then with none
# ---------------------------------------------------------------------------------------

const CASES = 8

function throw_full(k::Int, word::String)
    k == 1 && throw(
        Exceptions.IncorrectArgument(
            "wrong " * word;
            got=word * "\nsecond line",
            expected="at least 3",
            suggestion="give three",
            context="check",
        ),
    )
    k == 2 && throw(
        Exceptions.PreconditionError(
            "too early: " * word;
            reason="two\n" * word,
            suggestion="give three",
            context="check",
        ),
    )
    k == 3 && throw(
        Exceptions.NotImplemented(
            "no method for " * word;
            required_method="check(::Val{2})",
            suggestion="give three",
            context="check",
        ),
    )
    k == 4 && throw(
        Exceptions.ParsingError(
            "2 statements are not understood\nin " * word;
            location="line 3",
            suggestion="read the manual",
            context="block",
            issues=[
                Exceptions.Issue(
                    "unknown name " * word * "\nin the dynamics"; context="line 3"
                ),
                Exceptions.Issue("missing bound"; suggestion="add it"),
            ],
        ),
    )
    k == 5 && throw(
        Exceptions.AmbiguousDescription(
            (:a, Symbol(word), :(==), Symbol("a b"));
            candidates=["(:a, :b)", word],
            suggestion="complete it",
            context="check",
            diagnostic="unknown symbols",
        ),
    )
    k == 6 && throw(
        Exceptions.ExtensionError(
            :Plots, Symbol(word); message="to plot", feature="plots", context="check"
        ),
    )
    k == 7 && throw(
        Exceptions.SolverFailure(
            "no convergence of " * word;
            retcode=":Unstable",
            suggestion="reduce the step",
            context="solver",
        ),
    )
    return throw(Exceptions.ExtensionError()) # no dependency: the constructor throws its own error
end

function throw_bare(k::Int, word::String)
    k == 1 && throw(Exceptions.IncorrectArgument("wrong"))
    k == 2 && throw(Exceptions.PreconditionError("too early"))
    k == 3 && throw(Exceptions.NotImplemented("no method"))
    k == 4 && throw(Exceptions.ParsingError("not understood"))
    k == 5 && throw(Exceptions.AmbiguousDescription((Symbol(word),)))
    k == 6 && throw(Exceptions.ExtensionError(:Plots))
    k == 7 && throw(Exceptions.SolverFailure("no convergence"))
    return throw(Exceptions.AmbiguousDescription(()))
end

# each branch calls `print_it` on an exception of known type
function with_type(print_it::F, @nospecialize(e)) where {F}
    if e isa Exceptions.IncorrectArgument
        print_it(e)
    elseif e isa Exceptions.PreconditionError
        print_it(e)
    elseif e isa Exceptions.NotImplemented
        print_it(e)
    elseif e isa Exceptions.ParsingError
        print_it(e)
    elseif e isa Exceptions.AmbiguousDescription
        print_it(e)
    elseif e isa Exceptions.ExtensionError
        print_it(e)
    elseif e isa Exceptions.SolverFailure
        print_it(e)
    else
        println(Core.stdout, "another exception")
    end
    return nothing
end

plain(e) = showerror(Core.stdout, e)
colour(e) = showerror(IOContext(Core.stdout, :color => true), e)
text(e) = print(Core.stdout, sprint(showerror, e))

function show_exceptions(print_it::F, word::String) where {F}
    for full in (true, false), k in 1:CASES
        try
            full ? throw_full(k, word) : throw_bare(k, word)
        catch e
            with_type(print_it, e)
        end
        println(Core.stdout)
    end
    return nothing
end

# ---------------------------------------------------------------------------------------
# An issue
# ---------------------------------------------------------------------------------------

function show_issues()
    for issue in (
        Exceptions.Issue("a"),
        Exceptions.Issue("a\"\n"; context="b"),
        Exceptions.Issue("a"; suggestion="c", context="é"),
    )
        show(Core.stdout, issue)
        println(Core.stdout)
        println(Core.stdout, issue)
        println(Core.stdout, sprint(show, issue))
        println(Core.stdout, string(issue))
        println(Core.stdout, repr(issue))
        show(IOContext(Core.stdout, :color => true), issue)
        println(Core.stdout)
    end
    return nothing
end

# ---------------------------------------------------------------------------------------
# The traits: an object that has them, the objects of `CTBase.Data`, the trait values
# ---------------------------------------------------------------------------------------

struct Complete end
Traits.has_time_dependence_trait(::Complete) = true
Traits.time_dependence(::Complete) = Traits.NonAutonomous
Traits.has_variable_dependence_trait(::Complete) = true
Traits.variable_dependence(::Complete) = Traits.NonFixed
Traits.has_control_dependence_trait(::Complete) = true
Traits.control_dependence(::Complete) = Traits.WithControl
Traits.has_mutability_trait(::Complete) = true
Traits.mutability(::Complete) = Traits.InPlace

const FIELD = Data.VectorField(x -> -x)
const HAMILTONIAN = Data.Hamiltonian((t, x, p) -> x * p; is_autonomous=false)

say(what::String, value::Bool) = println(Core.stdout, what, ": ", value)

function read_traits()
    o = Complete()
    say("is_autonomous", Traits.is_autonomous(o))
    say("is_nonautonomous", Traits.is_nonautonomous(o))
    say("is_variable", Traits.is_variable(o))
    say("is_nonvariable", Traits.is_nonvariable(o))
    say("has_variable", Traits.has_variable(o))
    say("is_control_free", Traits.is_control_free(o))
    say("has_control", Traits.has_control(o))
    say("is_inplace", Traits.is_inplace(o))
    say("is_outofplace", Traits.is_outofplace(o))
    say("time_dependence", Traits.time_dependence(o) === Traits.NonAutonomous)
    say("variable_dependence", Traits.variable_dependence(o) === Traits.NonFixed)
    say("control_dependence", Traits.control_dependence(o) === Traits.WithControl)
    say("mutability", Traits.mutability(o) === Traits.InPlace)
    say("ad_trait", Traits.ad_trait(o) === Traits.WithoutAD)
    say(
        "variable_costate_trait",
        Traits.variable_costate_trait(o) === Traits.NoVariableCostate,
    )
    say("trait value, time", Traits.is_autonomous(Traits.Autonomous()))
    say("trait value, control", Traits.has_control(Traits.WithControl()))
    say("trait value, variable", Traits.has_variable(Traits.NoVariable()))
    say(
        "join_time_dependence",
        Traits.join_time_dependence(Traits.Autonomous, Traits.NonAutonomous) ===
        Traits.NonAutonomous,
    )
    say(
        "join_variable_dependence",
        Traits.join_variable_dependence(Traits.Fixed, Traits.Fixed) === Traits.Fixed,
    )
    say("vector field, autonomous", Traits.is_autonomous(FIELD))
    say("vector field, variable", Traits.is_variable(FIELD))
    say("vector field, in place", Traits.is_inplace(FIELD))
    say("Hamiltonian, autonomous", Traits.is_autonomous(HAMILTONIAN))
    say("Hamiltonian, variable", Traits.is_variable(HAMILTONIAN))
    return nothing
end

# ---------------------------------------------------------------------------------------
# The errors of the traits: an object without any trait, and one that declares traits
# without their accessors
# ---------------------------------------------------------------------------------------

struct Traitless end

struct Declared end
Traits.has_time_dependence_trait(::Declared) = true
Traits.has_variable_dependence_trait(::Declared) = true
Traits.has_control_dependence_trait(::Declared) = true
Traits.has_mutability_trait(::Declared) = true

function meet_error(f::F, o) where {F}
    try
        f(o)
        println(Core.stdout, "no error")
    catch e
        with_type(plain, e)
        println(Core.stdout)
    end
    return nothing
end

function meet_errors(o)
    meet_error(Traits.is_autonomous, o)
    meet_error(Traits.is_nonautonomous, o)
    meet_error(Traits.time_dependence, o)
    meet_error(Traits.is_variable, o)
    meet_error(Traits.is_nonvariable, o)
    meet_error(Traits.has_variable, o)
    meet_error(Traits.variable_dependence, o)
    meet_error(Traits.is_control_free, o)
    meet_error(Traits.has_control, o)
    meet_error(Traits.control_dependence, o)
    meet_error(Traits.is_inplace, o)
    meet_error(Traits.is_outofplace, o)
    meet_error(Traits.mutability, o)
    return nothing
end

function @main(args::Vector{String})::Cint
    # known at run time only, so that the messages are not computed by the compiler
    word = isempty(args) ? "nothing" : args[1]
    show_exceptions(plain, word)
    show_exceptions(colour, word)
    show_exceptions(text, word)
    show_issues()
    read_traits()
    meet_errors(Traitless())
    meet_errors(Declared())
    println(Core.stdout, "end of the program")
    return 0
end
