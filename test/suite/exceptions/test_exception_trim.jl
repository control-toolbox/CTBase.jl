module TestExceptionTrim

using Test: Test
using CTBase: Exceptions

const VERBOSE = isdefined(Main, :TestData) ? Main.TestData.VERBOSE : true
const SHOWTIMING = isdefined(Main, :TestData) ? Main.TestData.SHOWTIMING : true

# One exception of every type, with all its optional fields, then with none of them.
const FULL = (
    Exceptions.IncorrectArgument(
        "wrong"; got="a\nb", expected="c", suggestion="do\nthis", context="here"
    ),
    Exceptions.PreconditionError("early"; reason="r", suggestion="s", context="here"),
    Exceptions.NotImplemented(
        "missing"; required_method="f(::T)", suggestion="s", context="here"
    ),
    Exceptions.ParsingError(
        "two\nproblems";
        location="line 3",
        suggestion="s",
        context="block",
        issues=[
            Exceptions.Issue("first\nstatement"; context="line 3"),
            Exceptions.Issue("second"; suggestion="add it"),
        ],
    ),
    Exceptions.AmbiguousDescription(
        (:a, :(==), Symbol("a b"));
        candidates=["(:a, :b)", "(:c,)"],
        suggestion="s",
        context="here",
        diagnostic="unknown symbols",
    ),
    Exceptions.ExtensionError(
        :Plots, :Makie; message="to plot", feature="plots", context="here"
    ),
    Exceptions.SolverFailure("failed"; retcode=":Unstable", suggestion="s", context="here"),
)
const EMPTY = (
    Exceptions.IncorrectArgument("wrong"),
    Exceptions.PreconditionError("early"),
    Exceptions.NotImplemented("missing"),
    Exceptions.ParsingError("problem"),
    Exceptions.AmbiguousDescription((:a,)),
    Exceptions.ExtensionError(:Plots),
    Exceptions.SolverFailure("failed"),
)

# The text of each of them, as CTBase 0.30.20 displayed it.
const FULL_TEXTS = (
    """
    IncorrectArgument
    │
    │  wrong
    │
    │  Got       a
    │            b
    │  Expected  c
    │
    │  Context   here
    │  Hint      do
    │            this
    └─
    """,
    """
    PreconditionError
    │
    │  early
    │
    │  Reason   r
    │
    │  Context  here
    │  Hint     s
    └─
    """,
    """
    NotImplemented
    │
    │  missing
    │
    │  Method   f(::T)
    │
    │  Context  here
    │  Hint     s
    └─
    """,
    """
    ParsingError
    │
    │  two
    │  problems
    │
    │  Location  line 3
    │  Issues    1. first
    │               statement
    │               Context: line 3
    │            2. second
    │               Hint: add it
    │
    │  Context   block
    │  Hint      s
    └─
    """,
    """
    AmbiguousDescription
    │
    │  cannot find matching description
    │
    │  Diagnostic  Unknown symbols — none of the requested symbols appear in any available description
    │  Requested   (:a, :(==), Symbol("a b"))
    │  Available   (:a, :b)
    │              (:c,)
    │
    │  Context     here
    │  Hint        s
    └─
    """,
    """
    ExtensionError
    │
    │  missing dependencies to plot
    │
    │  Missing  Plots, Makie
    │
    │  Context  here
    │  Hint     Run: using Plots, Makie
    └─
    """,
    """
    SolverFailure
    │
    │  failed
    │
    │  Retcode  :Unstable
    │
    │  Context  here
    │  Hint     s
    └─
    """,
)
const EMPTY_TEXTS = (
    "IncorrectArgument\n│\n│  wrong\n└─\n",
    "PreconditionError\n│\n│  early\n└─\n",
    "NotImplemented\n│\n│  missing\n└─\n",
    "ParsingError\n│\n│  problem\n└─\n",
    "AmbiguousDescription\n│\n│  cannot find matching description\n│\n│  Requested  (:a,)\n└─\n",
    "ExtensionError\n│\n│  missing dependencies\n│\n│  Missing  Plots\n│\n│  Hint     Run: using Plots\n└─\n",
    "SolverFailure\n│\n│  failed\n└─\n",
)

# Places where an exception is thrown: a function, an inlined one, a macro. The frames of
# this file are not shown as a location (its path contains `/exception`), hence the function
# defined under the name of another file.
include_string(
    @__MODULE__,
    "\nfail_here() = throw(Exceptions.IncorrectArgument(\"wrong\"))",
    "user_code.jl",
)
@inline inlined_fail() = throw(Exceptions.IncorrectArgument("wrong"))
call_inlined() = inlined_fail()
macro fail()
    return :(throw(Exceptions.IncorrectArgument("wrong")))
end
fail_in_macro() = @fail

# Code that is run by the interpreter: its frames are not compiled ones.
module Interpreted
    Base.Experimental.@compiler_options compile = min optimize = 0 infer = false
    using CTBase: Exceptions
    fail_interpreted(x) = throw(Exceptions.IncorrectArgument("wrong"))
    call_interpreted(x) = fail_interpreted(x)
end

where_of(frame) = (frame.func, frame.file, Int(frame.line), frame.from_c, frame.inlined)

# Inferred type of what builds the fields: an element type `Any` is what made the display
# impossible to compile with `--trim`.
fields_type(e) = only(Base.return_types(Exceptions._build_primary_pairs, (typeof(e),)))
hints_type(e) = only(Base.return_types(Exceptions._build_secondary_pairs, (typeof(e),)))

"""
Tests for what lets `juliac --trim` compile the display of the exceptions, and for its text,
which must not change.
"""
function test_exception_trim()
    Test.@testset "Exception Display and Trimming" verbose = VERBOSE showtiming = SHOWTIMING begin
        Test.@testset "exact text: $(nameof(typeof(e)))" for (e, text) in (
            zip(FULL, FULL_TEXTS)..., zip(EMPTY, EMPTY_TEXTS)...
        )
            Test.@test sprint(showerror, e) == text
            Test.@test sprint(Exceptions._print_body, e) == split(text, '\n'; limit=2)[2]
            colored = sprint(showerror, e; context=:color => true)
            Test.@test replace(colored, r"\e\[[0-9;]*m" => "") == text
        end

        Test.@testset "fields of a concrete type: $(nameof(typeof(e)))" for e in EMPTY
            Test.@test isconcretetype(Exceptions._Field)
            Test.@test fields_type(e) === Vector{Exceptions._Field}
            Test.@test hints_type(e) === Vector{Exceptions._Field}
        end

        Test.@testset "symbols are shown as Julia does" begin
            for name in (
                split(
                    "a x1 é x! _ true 1x a.b @m a\"b a\\b a\$b : :: := = == === => + - * ^ ! && ≤ ∈ → . .. ... ? \$ += .+ end in isa where ' √ //",
                )...,
                "",
                " ",
                "a b",
                "a\nb",
            )
                s = Symbol(name)
                Test.@test Exceptions._symbol_text(s) == repr(s)
                Test.@test Exceptions._description_text((s,)) == string((s,))
                Test.@test Exceptions._description_text((s, :a)) == string((s, :a))
            end
            Test.@test Exceptions._description_text(()) == "()"
            Test.@test Exceptions._join_symbols((:a, Symbol("b c"))) == "a, b c"
        end

        Test.@testset "an issue is shown as Julia does by default" begin
            for issue in (
                    Exceptions.Issue("a"),
                    Exceptions.Issue("a \"b\"\n\$c é"; context="line 3"),
                    Exceptions.Issue(""; suggestion="s", context="\\t"),
                ),
                context in (
                    :module => Main,
                    :module => nothing,
                    :module => Exceptions, # where `Issue` is visible
                    :compact => true,
                    :color => true,
                )

                Test.@test sprint(show, issue; context=context) ==
                    sprint(Base.show_default, issue; context=context)
            end
            Test.@test string(Exceptions.Issue("a"; context="b")) ==
                "CTBase.Exceptions.Issue(\"a\", nothing, \"b\")"
        end

        Test.@testset "location" begin
            function shown_by(f)
                try
                    f()
                catch e
                    return (
                        first(split(sprint(showerror, e), '\n')),
                        where_of.(Exceptions._caught_stacktrace()),
                        where_of.(stacktrace(catch_backtrace())),
                    )
                end
            end
            header, _, _ = shown_by(fail_here)
            Test.@test header == "IncorrectArgument → fail_here, user_code.jl:2"
            header, _, _ = shown_by() do
                include_string(
                    @__MODULE__, "\n\nthrow(Exceptions.ParsingError(\"a\"))", "top.jl"
                )
            end
            Test.@test startswith(
                header, "LoadError: ParsingError → top-level scope, top.jl:3"
            )
            for f in (
                fail_here,
                call_inlined,
                fail_in_macro,
                () -> Interpreted.call_interpreted(1),
                () ->
                    Core.eval(@__MODULE__, :(throw(Exceptions.IncorrectArgument("wrong")))),
                () -> Core.eval(@__MODULE__, :(@fail)),
                () -> include_string(@__MODULE__, "\n\nbegin\n  x = 1\n  fail_here()\nend"),
            )
                _, frames, expected = shown_by(f)
                Test.@test !isempty(frames)
                Test.@test frames == expected
            end
            # no exception is being handled
            Test.@test isempty(Exceptions._caught_stacktrace())
        end
    end
end

end # module

test_exception_trim() = TestExceptionTrim.test_exception_trim()
