# The location shown on the first line of the display of an exception.
#
# A program compiled with `juliac --trim` must be able to reach everything `showerror`
# calls, whether it runs it or not. `Base.stacktrace` cannot be compiled that way, because of
# the frames of interpreted code (`Base.InterpreterIP`): what it reads in them has no known
# type. They are looked up here instead, with known types and the same result. The frames of
# compiled code are looked up by Base since Julia 1.13, and here on Julia 1.12.
#
# This reads internals of Julia, which a new version may change. It is therefore used only on
# the versions it was tested on; on any other one, the stack trace is that of Base, and only
# `juliac --trim` is lost. To raise the bound: run the tests of the display on the new
# version, and compile a program that prints an exception.

"""
$(TYPEDSIGNATURES)

Extract stacktrace frames that are relevant to user code.
Filters out Julia stdlib.

# Arguments
- `st::Vector`: Stacktrace from `stacktrace(catch_backtrace())`

# Returns
- `Vector`: Filtered stacktrace frames
"""
function _extract_user_frames(st::Vector)
    user_frames = filter(st) do frame
        file_str = string(frame.file)
        # Keep frames that are NOT from Julia stdlib or exception display internals
        return !contains(file_str, ".julia/") &&
               !contains(file_str, "juliaup/") &&
               !contains(file_str, "/macros.jl") &&
               !contains(file_str, "/exception") &&
               !contains(file_str, "display.jl") &&
               !contains(file_str, "Base.jl") &&
               !contains(file_str, "boot.jl")
    end
    return user_frames
end

@static if v"1.12" <= VERSION < v"1.14-"
    # In this module, `Core` is `CTBase.Core`.
    const JuliaCore = Base.Core

    """
    $(TYPEDSIGNATURES)

    Append to `frames` the frames of statement `pc` of interpreted code, read in its debug
    information, as `Base.IRShow.append_scopes!` does.

    # Arguments
    - `frames::Vector{StackTraces.StackFrame}`: The frames found so far.
    - `pc::Int`: The index of the statement.
    - `info::JuliaCore.DebugInfo`: The debug information of the code.
    - `def`: What the code belongs to: a method, a method instance, a module (top level) or
      a symbol.

    # Returns
    - `Nothing`
    """
    function _push_interpreted_frames!(
        frames::Vector{StackTraces.StackFrame},
        pc::Int,
        info::JuliaCore.DebugInfo,
        @nospecialize(def),
    )
        while true
            info.def isa Symbol || (def = info.def)
            line, edge, next_pc = Int.(Base.IRShow.getdebugidx(info, pc))
            linetable = info.linetable
            if linetable === nothing || pc <= 0 || line < 0
                func = Base.IRShow.normalize_method_name(def)::Symbol
                file = Base.IRShow.debuginfo_file1(info)::Symbol
                inlined = !isempty(frames) # as Base: every scope but the first
                push!(
                    frames,
                    StackTraces.StackFrame(
                        func, file, max(line, 0), nothing, false, inlined, UInt64(0)
                    ),
                )
            else
                _push_interpreted_frames!(frames, line, linetable::JuliaCore.DebugInfo, def)
            end
            edge == 0 && return nothing
            # the next scope is the body of a macro
            def = Symbol("macro expansion")
            info = info.edges[edge]::JuliaCore.DebugInfo
            pc = next_pc
        end
    end

    """
    $(TYPEDSIGNATURES)

    Frames of interpreted code, innermost first: the counterpart of
    `StackTraces.lookup(ip)` that `juliac --trim` can compile. Only the function, the file
    and the line of the frames are filled.

    # Arguments
    - `ip::Base.InterpreterIP`: An element of a backtrace.

    # Returns
    - `Vector{StackTraces.StackFrame}`: At least one frame.
    """
    function _interpreted_frames(ip::Base.InterpreterIP)
        frames = StackTraces.StackFrame[]
        code = ip.code
        # without debug information: the method as a whole, or the top level
        func, file, line = Symbol("top-level scope"), Symbol(""), 0
        def = code isa JuliaCore.CodeInstance ? code.def : code
        def isa JuliaCore.ABIOverride && (def = def.def)
        method = def isa JuliaCore.MethodInstance ? def.def : nothing
        if method isa Method
            func, file, line = method.name, method.file, Int(method.line)
        end
        info = if code isa JuliaCore.CodeInstance
            code.inferred
        elseif method isa Method
            method.source
        else
            code
        end
        if info isa JuliaCore.CodeInfo
            debuginfo = info.debuginfo
            owner = code isa JuliaCore.CodeInfo ? StackTraces : code # a module: the top level
            pc = max(Int(ip.stmt) + 1, 0) # `ip.stmt` starts at 0
            debuginfo isa JuliaCore.DebugInfo &&
                _push_interpreted_frames!(frames, pc, debuginfo, owner)
        end
        isempty(frames) && push!(
            frames,
            StackTraces.StackFrame(func, file, line, nothing, false, false, UInt64(0)),
        )
        return frames
    end

    """
    $(TYPEDSIGNATURES)

    Frames of compiled code, innermost first: `StackTraces.lookup(ip)`, or on Julia 1.12,
    where `juliac --trim` cannot compile it, its counterpart with known types.

    # Arguments
    - `ip::Ptr{Cvoid}`: An element of a backtrace.

    # Returns
    - `Vector{StackTraces.StackFrame}`: At least one frame.
    """
    function _compiled_frames(ip::Ptr{Cvoid})
        @static if VERSION >= v"1.13-"
            return StackTraces.lookup(ip)
        else
            infos = ccall(
                :jl_lookup_code_address, Any, (Ptr{Cvoid}, Cint), ip, false
            )::JuliaCore.SimpleVector
            isempty(infos) && return [StackTraces.UNKNOWN]
            frames = StackTraces.StackFrame[]
            for i in 1:length(infos)
                info = infos[i]::JuliaCore.SimpleVector
                func, file, line = info[1]::Symbol, info[2]::Symbol, info[3]::Int
                from_c, inlined = info[5]::Bool, info[6]::Bool
                push!(
                    frames,
                    StackTraces.StackFrame(
                        func, file, line, nothing, from_c, inlined, UInt64(ip)
                    ),
                )
            end
            return frames
        end
    end

    """
    $(TYPEDSIGNATURES)

    Stack trace of the exception being handled, without the C frames, as
    `stacktrace(catch_backtrace())`; empty when no exception is being handled.

    # Returns
    - `Vector{StackTraces.StackFrame}`: The frames, innermost first.
    """
    function _caught_stacktrace()
        frames = StackTraces.StackFrame[]
        for ip in catch_backtrace()
            found = if ip isa Base.InterpreterIP
                _interpreted_frames(ip)
            else
                _compiled_frames(ip)
            end
            for frame in found
                frame.from_c || push!(frames, frame)
            end
        end
        return frames
    end
else
    """
    $(TYPEDSIGNATURES)

    Stack trace of the exception being handled, without the C frames; empty when no
    exception is being handled.

    # Returns
    - `Vector{StackTraces.StackFrame}`: The frames, innermost first.
    """
    _caught_stacktrace() = stacktrace(catch_backtrace())
end
