# to run the documentation generation: julia --project=docs docs/make.jl
# to serve the documentation (option 1 — handles clean URLs natively):
#   npx serve docs/build/1 --listen 5173
# to serve the documentation (option 2 — Julia only):
#   julia --project=docs -e 'using LiveServer; LiveServer.serve(dir="docs/build/1", single_page=true)'
# note: single_page=true is required so that reloading /getting-started serves the correct HTML
# Append (not prepend): docs/Manifest.toml must win for shared deps; the repo root is only
# needed to find the local CTBase. Prepending it lets the root environment shadow docs/ and
# breaks the precompilation of extensions on weak dependencies installed only in docs/.
push!(LOAD_PATH, joinpath(@__DIR__))
push!(LOAD_PATH, joinpath(@__DIR__, ".."))

using Documenter
using DocumenterVitepress
using DocumenterInterLinks
using CTBase
using Markdown
using MarkdownAST: MarkdownAST

# trigger extensions
using Test
using Coverage
using DifferentiationInterface
using Mooncake: Mooncake
using Plots
using CairoMakie: CairoMakie, Makie   # qualified `using`: loads CairoMakie and exposes
# CairoMakie/Makie without importing Makie's `plot`/`plot!`
# into Main (avoids clashing with Plots in `@docs` blocks).

# DocumenterVitepress picks the highest-priority MIME type a plot object responds to
# (image/png: 4.0 over image/svg+xml: 3.0) — the opposite of Documenter.HTML, which
# prefers SVG. Both Plots.jl and CairoMakie respond to `image/png`, so PNG wins for
# every figure unless it is disabled. Set once here so it covers every page, present
# or future. See ct-conventions SITE12 (plots are rendered as SVG).
Base.showable(::MIME"image/png", ::Plots.Plot) = false
CairoMakie.activate!(; type="svg")
Base.showable(::MIME"image/png", ::CairoMakie.Makie.Figure) = false

# Make extension modules available in Main so that @docs blocks can resolve
# qualified bindings like CTFlowsSciMLIntegrator.SciMLIntegrationResult.
for _ext_sym in (
    :TestRunner,
    :CoveragePostprocessing,
    :DocumenterReference,
    :DocumenterProgress,
    :CTBaseDifferentiationInterface,
    :CTBaseMooncake,
    :CTBasePlots,
    :CTBaseMakie,
)
    _m = Base.get_extension(CTBase, _ext_sym)
    isnothing(_m) || @eval Main const $_ext_sym = $_m
end

# ═══════════════════════════════════════════════════════════════════════════════
# Configuration
# ═══════════════════════════════════════════════════════════════════════════════
# if draft is true, then the julia code from .md is not executed
# to disable the draft mode in a specific markdown file, use the following:
#=
```@meta
Draft = false
```
=#
draft = false # Draft mode: if true, @example blocks in markdown are not executed

# ═══════════════════════════════════════════════════════════════════════════════
# Cross-package links (InterLinks)
# ═══════════════════════════════════════════════════════════════════════════════
links = InterLinks(
    "CTBase" => (
        "https://control-toolbox.org/CTBase.jl/stable/",
        joinpath(@__DIR__, "build", "1", "objects.inv"),
        "https://control-toolbox.org/CTBase.jl/stable/objects.inv",
    ),
)

# ═══════════════════════════════════════════════════════════════════════════════
# Docstrings from external packages
# ═══════════════════════════════════════════════════════════════════════════════
const DocumenterReference = Base.get_extension(CTBase, :DocumenterReference)
const CoveragePostprocessing = Base.get_extension(CTBase, :CoveragePostprocessing)
const TestRunner = Base.get_extension(CTBase, :TestRunner)

if !isnothing(DocumenterReference)
    DocumenterReference.reset_config!()
end

Modules = [Base]
for Module in Modules
    isnothing(DocMeta.getdocmeta(Module, :DocTestSetup)) &&
        DocMeta.setdocmeta!(Module, :DocTestSetup, :(using $Module); recursive=true)
end

# ═══════════════════════════════════════════════════════════════════════════════
# Repository configuration
# ═══════════════════════════════════════════════════════════════════════════════
repo_url = "github.com/control-toolbox/CTBase.jl"
src_dir = abspath(joinpath(@__DIR__, "..", "src"))
#ext_dir = abspath(joinpath(@__DIR__, "..", "ext"))
push_preview = get(ENV, "DOCUMENTER_PUSH_PREVIEW", "false") == "true"
deploy_decision = Documenter.deploy_folder(
    Documenter.auto_detect_deploy_system();
    repo=repo_url,
    devbranch="main",
    devurl="dev",
    push_preview=push_preview,
)

# Helper to build absolute paths
# Helper to build absolute paths (reused in api_reference.jl, but passed as arg)
# src(...) defined above

# Include the API reference manager
include("api_reference.jl")

# ═══════════════════════════════════════════════════════════════════════════════
# Build documentation
# ═══════════════════════════════════════════════════════════════════════════════

with_api_reference(src_dir) do api_pages
    return makedocs(;
        draft=draft,
        remotes=nothing, # Disable remote links. Needed for DocumenterReference
        plugins=[links],
        # `:external_cross_references` — the self-referencing `InterLinks` "CTBase"
        # entry only resolves against `build/1/objects.inv`, absent on the very first
        # build of a fresh checkout; that first build then completes with @errors and
        # produces the inventory, and a second build is clean (see ct-conventions
        # SITE5). Matches CTModels.jl.
        warnonly=[:cross_references, :external_cross_references],
        sitename="CTBase.jl",
        format=DocumenterVitepress.MarkdownVitepress(;
            repo=repo_url,
            devbranch="main",
            devurl="dev",
            sidebar_drawer=true,
            deploy_decision=deploy_decision,
        ),
        pages=[
            "Getting Started" => "getting-started.md",
            "Core Concepts" => [
                "Exceptions" => joinpath("guide", "exceptions.md"),
                "Traits" => joinpath("guide", "traits.md"),
                "Data" => joinpath("guide", "data.md"),
                "Descriptions" => joinpath("guide", "descriptions.md"),
            ],
            "Strategies & Options" => [
                "Options System" => joinpath("guide", "options-system.md"),
                "Implementing a Strategy" =>
                    joinpath("guide", "implementing-a-strategy.md"),
                "Strategy Parameters" => joinpath("guide", "strategy-parameters.md"),
                "Orchestration & Routing" =>
                    joinpath("guide", "orchestration-and-routing.md"),
                "Differentiation" => joinpath("guide", "differentiation.md"),
            ],
            "Developer Tools" => [
                "Test Runner" => joinpath("guide", "test-runner.md"),
                "Coverage" => joinpath("guide", "coverage.md"),
                "Documentation Progress" =>
                    joinpath("guide", "documentation-progress.md"),
                "Performance" => joinpath("guide", "performance.md"),
                "API Documentation" => joinpath("guide", "api-documentation.md"),
                "Color System" => joinpath("guide", "color-system.md"),
            ],
            "Utilities" => [
                "Interpolation" => joinpath("guide", "interpolation.md"),
                "Unicode Helpers" => joinpath("guide", "unicode.md"),
                "Plotting Engine" => joinpath("guide", "plotting.md"),
            ],
            "API Reference" => api_pages,
        ],
    )
end

# ═══════════════════════════════════════════════════════════════════════════════
# Deploy documentation to GitHub Pages
# ═══════════════════════════════════════════════════════════════════════════════
bases_file = joinpath(@__DIR__, "build", "bases.txt")
if !deploy_decision.all_ok
    reason = if get(ENV, "GITHUB_EVENT_NAME", "") == "pull_request" && !push_preview
        "no preview requested (label `documentation push preview` absent)"
    else
        "the deployment criteria above are not met"
    end
    @info "Skipping deployment: $(reason)."
elseif !isfile(bases_file)
    @info "Skipping deployment: no bases were built (prerelease with existing higher stable release)."
else
    # PR previews are opt-in: CTActions sets DOCUMENTER_PUSH_PREVIEW to "true" only on a
    # PR carrying the `documentation push preview` label.
    DocumenterVitepress.deploydocs(;
        repo=repo_url * ".git", devbranch="main", push_preview=push_preview
    )
end
