# Checks that CTBase compiles with `juliac --trim=safe`: compiles `consumer.jl`, runs it, and
# compares its text with the one of `julia`. Run by the workflow `Trim.yml`, or by hand:
#   julia --startup-file=no test/trim/check.jl [path of CTBase]
#
# For the current release of Julia only: `src/Exceptions/location.jl` reads internals of
# Julia, and is bounded to the versions it was tested on.

using Pkg: Pkg

const JULIAC_VERSION = "0.3.12"
const CONSUMER = joinpath(@__DIR__, "consumer.jl")
const PACKAGE = abspath(isempty(ARGS) ? joinpath(@__DIR__, "..", "..") : ARGS[1])

function fail(message::String)
    println("\nFAILED: ", message)
    if VERSION >= v"1.14-"
        println(
            "This is Julia $VERSION. The display of the exceptions compiles only on the versions ",
            "in the bound of `src/Exceptions/location.jl` (`@static if ... VERSION < ...`). ",
            "If the bound excludes this version, test the file on it, then raise the bound.",
        )
    end
    # shown by GitHub on the page of the pull request
    haskey(ENV, "GITHUB_ACTIONS") && println("::error title=juliac --trim=safe::", message)
    return exit(1)
end

function julia(project::String, args...)
    return `$(Base.julia_cmd()) --startup-file=no --project=$project $args`
end

# Output and success of a command, without an exception: the message of a failed process can
# quote its whole environment.
function capture(cmd::Cmd)
    out = IOBuffer()
    process = run(pipeline(ignorestatus(cmd); stdout=out, stderr=out))
    return String(take!(out)), success(process)
end

# The same text in the two runs. A compiled program has no names of functions to read, hence
# two differences, by design:
#   - no location after the name of an exception, on the first line of its display;
#   - a trait error names the accessor of the trait, not the function called.
const LOCATION = r"^((?:\e\[\d+m)?[A-Z]\w+(?:\e\[0m)?) (?:\e\[2m)?→.*$"m
const CALLER = r"Cannot call \w+ on object"
function comparable(text::String)
    return replace(text, LOCATION => s"\1", CALLER => "Cannot call (function) on object")
end

function compare(compiled::String, interpreted::String)
    a = split(comparable(compiled), '\n')
    b = split(comparable(interpreted), '\n')
    a == b && return length(a)
    i = something(
        findfirst(i -> a[i] != b[i], 1:min(length(a), length(b))),
        min(length(a), length(b)) + 1,
    )
    println("First difference, line $i:")
    println("  compiled: ", repr(get(a, i, "(no line)")))
    println("  julia:    ", repr(get(b, i, "(no line)")))
    return fail("the compiled program does not print the same text as `julia`")
end

function main()
    dir = mktempdir()
    juliac = joinpath(dir, "juliac")
    env = joinpath(dir, "env")
    exe = joinpath(dir, "consumer")

    println("Julia $VERSION, JuliaC $JULIAC_VERSION, CTBase in $PACKAGE")
    Pkg.activate(juliac)
    Pkg.add(; name="JuliaC", version=JULIAC_VERSION)
    Pkg.activate(env)
    Pkg.develop(; path=PACKAGE)

    # a stale environment would test another CTBase
    path, ok = capture(julia(env, "-e", "using CTBase; print(pathof(CTBase))"))
    ok || (println(path); fail("CTBase does not load"))
    loaded = last(split(path, '\n'))
    ispath(loaded) && realpath(loaded) == realpath(joinpath(PACKAGE, "src", "CTBase.jl")) ||
        fail("the environment loads $loaded, not the CTBase of $PACKAGE")

    # No `--verbose`: JuliaC then prints its commands with the whole environment, secrets
    # included. The lines with a command are left out for the same reason.
    compile = "using JuliaC; JuliaC.main(ARGS)"
    options = [
        "--output-exe", "consumer", "--project", env, "--trim=safe", "--experimental"
    ]
    command = julia(juliac, "-e", compile, "--", options..., CONSUMER)
    log, ok = capture(Cmd(command; dir)) # the executable is written in the current folder
    for line in eachline(IOBuffer(log))
        hidden = occursin("setenv(", line)
        println(hidden ? "[command not shown: it holds the environment]" : line)
    end
    # JuliaC can link a program and report success with refused calls: they are counted
    refused = count(r"^(?:Verifier error|Error) #"m, log)
    refused == 0 || fail("$refused call(s) refused by `juliac --trim=safe`")
    ok && isfile(exe) || fail("JuliaC did not compile the program")

    compiled, ok = capture(`$exe word`)
    ok || (println(compiled); fail("the compiled program stopped with an error"))
    interpreted, ok = capture(julia(env, CONSUMER, "word"))
    ok || (println(interpreted); fail("the program stopped with an error under `julia`"))
    endswith(interpreted, "end of the program\n") ||
        fail("the program did not run to its end")

    lines = compare(compiled, interpreted)
    println("\nOK: no refused call, and the same text as `julia` ($lines lines)")
    return nothing
end

main()
