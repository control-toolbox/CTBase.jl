# Changelog

All notable changes to CTBase will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### 🧪 Testing

- **A CI job checks that CTBase compiles with `juliac --trim=safe`** ([#704](https://github.com/control-toolbox/CTBase.jl/pull/704)): the workflow `Trim` compiles one program (`test/trim/consumer.jl`) on the current release of Julia, fails if a call is refused, and compares its output with the one of `julia`. It covers the display of the seven exceptions and of an `Issue`, the traits, and the errors of a missing trait.
- **The check itself is the shared workflow `trim.yml` of CTActions** ([#706](https://github.com/control-toolbox/CTBase.jl/pull/706)): `test/trim/check.jl` is removed, and `test/trim/trim.toml` holds what is specific to CTBase.
- **The tests of `main` run once a week** ([#707](https://github.com/control-toolbox/CTBase.jl/pull/707)) on Ubuntu, with the latest versions of the dependencies that the bounds allow, and open an issue on failure: workflow `WeeklyTests`.

### ✅ Compatibility

- **No breaking changes**: tests and CI only. See [BREAKING.md](BREAKING.md).

## [0.30.22] - 2026-12-14

### 🛠 Enhancements

- **`Exceptions` and `Traits`: two more paths compile with `juliac --trim=safe`**, on Julia 1.13 ([#701](https://github.com/control-toolbox/CTBase.jl/pull/701)), after the display of the exceptions ([#698](https://github.com/control-toolbox/CTBase.jl/pull/698)):
  - `show` of an `Exceptions.Issue`, as in `println(issue)`: it has its own method, with the text Julia shows by default.
  - the error thrown when a trait is asked of an object that does not have it, as in `is_autonomous(1)`: a program that calls a predicate on such an object can be compiled. The message is unchanged under `julia`; in a compiled program, where the name of the calling function is not available, it names the accessor of the trait (`time_dependence`).

### 🧪 Testing

- Text of an `Issue` compared with the one Julia shows by default; message of every function of the four strict trait families on an object without the trait, interpreted code included.

### ✅ Compatibility

- **No breaking changes**: no public name, field, constructor or displayed text changes. See [BREAKING.md](BREAKING.md).

## [0.30.21] - 2026-12-14

### 🛠 Enhancements

- **`Exceptions`: the display compiles with `juliac --trim=safe`** ([#696](https://github.com/control-toolbox/CTBase.jl/issues/696), [#698](https://github.com/control-toolbox/CTBase.jl/pull/698)): a compiled program that catches one of the seven exceptions can print it with `showerror`, with or without colour, and with `sprint(showerror, e)`. The fields to display have a concrete type, and the frames of interpreted code, which `stacktrace` cannot read in a compiled program, are looked up by CTBase, on Julia 1.13. Under `julia` the display is unchanged, location included; a compiled program prints the same text without the location.

### 🧪 Testing

- Exact text of the display of every exception, type of its fields, text of the symbols, and stack trace compared with the one of Julia, interpreted code included.

### 📚 Documentation

- Guide page *Exceptions*: the exceptions in a compiled program.

### ✅ Compatibility

- **No breaking changes**: no public name, field, constructor or displayed text changes. See [BREAKING.md](BREAKING.md).

## [0.30.20] - 2026-12-13

First stable release since 0.30.18: the content of 0.30.19-beta, unchanged. See the entry of 0.30.19-beta below for the details.

### ✨ New Features

- **`Traits`: time-dependence tags are concrete** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): `Autonomous` and `NonAutonomous` are empty structs, and the predicates and accessors of time, variable and control dependence accept trait values.
- **`Traits.NoVariable` and `Traits.WithVariable`** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): aliases of `Fixed` and `NonFixed`.
- **`Exceptions.Issue`, and `ParsingError` with several problems** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): the optional keywords `context` and `issues` of `ParsingError`.

### 📚 Documentation

- Guide pages *Traits* and *Exceptions* ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)); the DeepWiki badge is served by shields.io ([#690](https://github.com/control-toolbox/CTBase.jl/pull/690)).

### ✅ Compatibility

- **No breaking change** since 0.30.18: additions, and two abstract types without subtypes made concrete. See [BREAKING.md](BREAKING.md).

## [0.30.19-beta] - 2026-12-12

### ✨ New Features

- **`Traits`: time-dependence tags are concrete** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): `Autonomous` and `NonAutonomous` were abstract types; they are now empty structs, as the tags of the other families, so that `Autonomous()` is a value. The predicates and accessors of time, variable and control dependence accept such values: `is_autonomous(Autonomous())`, `has_control(WithControl())`.
- **`Traits.NoVariable` and `Traits.WithVariable`** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): aliases of `Fixed` and `NonFixed`, in the words of an optimal control problem.
- **`Exceptions.Issue`, and `ParsingError` with several problems** ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)): `ParsingError` takes two new optional keywords, `context` and `issues`, a vector of `Issue` (`msg`, `suggestion`, `context`), shown as a numbered list. A parser can thus report every problem at once.

### 🧪 Testing

- Concrete time-dependence tags, trait values, aliases, `Issue`, and the construction and display of a `ParsingError` with issues.

### 📚 Documentation

- Guide pages *Traits* and *Exceptions* ([#691](https://github.com/control-toolbox/CTBase.jl/pull/691)).
- The DeepWiki badge is served by shields.io ([#690](https://github.com/control-toolbox/CTBase.jl/pull/690)).

### ✅ Compatibility

- **No breaking change**: additions, and two abstract types without subtypes made concrete. See [BREAKING.md](BREAKING.md).

## [0.30.18] - 2026-12-03

### ✨ New Features

- **`DevTools.track_documentation_build`** ([#681](https://github.com/control-toolbox/CTBase.jl/issues/681), [#682](https://github.com/control-toolbox/CTBase.jl/pull/682)): follows a documentation build page by page, through the new `DocumenterProgress` extension (trigger: `Documenter`). It prints which page is being expanded with a `k/N` counter and the time of each page, tagging the pages built in draft mode and announcing the global draft mode; at the end it reports where the time went, with no assumption on the distribution of the times: how many pages make 50, 80 and 90% of the time, the critical pages with their compile share, the light pages, an optional breakdown per section, and an optional TSV file. No Documenter method is redefined: the extension adds its own stages to the Documenter pipeline. The options are `Options.OptionDefinition`s, validated when the function is called; a relative `tsv_path` is resolved against the caller's directory, not the docs root where `makedocs` runs. The tracker prints nothing with `doctest = :only`.

### 🐛 Bug Fixes

- **`plot!`: the y-limits follow the overlaid solution** ([#686](https://github.com/control-toolbox/CTBase.jl/issues/686)): `render!` left the limits of the first `render` untouched, so a larger curve overlaid on a cell whose limits had been pinned was clipped. The renderer pins numeric limits itself in two cases, the guard of a (near-)constant series (`:auto_guarded`) and the room above the data of a cell with annotations; it now keeps, for those cells, the range of the data drawn so far (`Plotting.YLimsTrack`) and re-resolves the limits over the union at each `render!` (Plots and Makie backends). The lowering no longer resolves the guard into a tuple of the IR (cells carry `ylims = :auto_guarded`, resolved by the renderer), which is what lets the renderer tell its own limits from a tuple given by the user. A `ylims` given by the user still wins.
- **ForwardDiff through a flow: no "Cannot determine ordering of Dual tags"** ([#680](https://github.com/control-toolbox/CTBase.jl/issues/680)): the first `NonlinearSolve` shooting of a session through a flow, with ForwardDiff, failed on the ordering of the tags. ForwardDiff orders the tags of nested `Dual` numbers by a counter, and the count of a tag computed while a package was precompiling (here `NonlinearSolveTag`) is stored in its package image while the counter starts again from zero in a new session (JuliaDiff/ForwardDiff.jl#714): the outer tag counted more than the inner tag of the Hamiltonian gradient. The functions that `Differentiation` gives to an AD backend are now wrapped in `Differentiation.ADFunction`, and a new extension `CTBaseForwardDiff` orders their tags by nesting (the tag of a function differentiated at a `Dual{T}` value is inside `T`), and by the counter otherwise.

### 🧪 Testing

- `test_forwarddiff_tag_order.jl`: an outer tag with a high count, defined by the test, emulates a tag counted while precompiling, so that the test fails without the extension in any session; order of nested tags one and two levels deep, fallback on the counter, and gradients and partial derivatives of `Differentiation` at `Dual` numbers of that outer tag.
- `test_documenter_progress_options.jl`, `test_documenter_progress_report.jl` and `test_documenter_progress_stages.jl`: validation of the options, statistics and report on synthetic data (ten similar pages, one dominant page, a flat distribution, a single critical page on a small site, degenerate inputs), and a real four-page Documenter build (relative `tsv_path`, `doctest = :only`, duration rounding); a stub case in `test_extension_stubs.jl`.

### 📚 Documentation

- New guide page, *Documentation Progress*, and the API reference of the extension.

### 📦 Dependencies

- **ForwardDiff** is a new weak dependency (compat `"1"`, as in the test target): it activates the extension `CTBaseForwardDiff` ([#680](https://github.com/control-toolbox/CTBase.jl/issues/680)). Nothing changes for a package that does not load ForwardDiff.

### ✅ Compatibility

- **No breaking change**: a new type `Differentiation.ADFunction` (not exported) and a new weak dependency, ForwardDiff.
- **No breaking change**: a new exported function of `DevTools`, and a new weak-dependency extension.

## [0.30.17] - 2026-12-01

### ✨ New Features

- **`Differentiation.as_ad_backend`** ([#676](https://github.com/control-toolbox/CTBase.jl/issues/676), [#677](https://github.com/control-toolbox/CTBase.jl/pull/677)): turns the value of an `ad_backend=` keyword into a strategy. A strategy (`AbstractADBackend`) is returned as it is; an ADTypes backend, such as `AutoForwardDiff(chunksize=1)`, is wrapped in a `DifferentiationInterface{CPU}`. CTLie and CTFlows call it, so that every `ad_backend=` keyword accepts both forms, as `Flow(…; ad_backend=AutoForwardDiff())` already does. A GPU backend still needs the strategy, `DifferentiationInterface{GPU}(…)`.

### 🧪 Testing

- `test_as_ad_backend.jl`: identity on strategies (CPU, GPU, a fake one), wrapping of ADTypes backends, inferred parameter, `MethodError` on anything else.

### ✅ Compatibility

- **No breaking change**: a new exported function of `Differentiation`.

## [0.30.16] - 2026-12-01

### ✨ New Features

- **Producer defaults in the plotting IR** ([#672](https://github.com/control-toolbox/CTBase.jl/issues/672)): `Plotting.Series` and `Plotting.Panel` take a `defaults` keyword, kept apart from `style`. A case layer puts there its own defaults (a line width, a series type), and the user's group style in `style`. The lowering gives the `defaults` of a panel to each of its series, and the pretty display shows them.

### 🐛 Bug Fixes

- **One precedence rule for the attributes of a series, the same with Plots and Makie** ([#672](https://github.com/control-toolbox/CTBase.jl/issues/672)): `defaults` < the series keywords of `render` / `render!` < `style` < `backend_kwargs`. The rule lives once in `Plotting._series_attributes`, which both backends call. Before, Plots let the style overwrite a keyword of the call even when the style only held a default (`plot(sol; linewidth=3)` kept a width of 2), and Makie let the keyword overwrite the style of the series (`color=:red` beat `state_style=(color=:blue,)`).
- **Plots: the precedence does not depend on how an attribute is spelled**: the keys of every layer are renamed to the canonical names of Plots before merging, so `lw` and `linewidth`, `c` and `color` are one attribute. Before, an alias in the call won over the canonical name in the style.
- **Makie: no crash on a keyword foreign to the plot type**: `marker` / `markersize` are dropped from a `lines!` / `stairs!` series and `linewidth` / `linestyle` from a `scatter!` series; before, `Makie.plot(sol; marker=:circle)` threw `Invalid attribute`. A `seriestype` keyword is now honoured, as with Plots, unless the style of the series sets one.
- **Makie: a series hidden by its style stays hidden**: `alpha = 0` in the style is no longer overridden by an `alpha` keyword of the call.

### 🔄 Refactoring

- The draw order (`z_order`, now read from `style` then `defaults`) and its ranking are shared by the backends (`Plotting._z_order`, `Plotting._z_rank`) instead of being duplicated in each extension.

### 🧪 Testing

- `test_attributes.jl` tests the precedence rule without backend; `test_precedence.jl` draws one table of cases with Plots and with Makie and reads back the native objects, so a backend that departs from the rule, or from the other backend, fails.

### ✅ Compatibility

- **No breaking change in the API**: `defaults` is a new keyword with an empty default, and the positional constructors `Series(x, y, label, style)` and `Panel(x, title, labels, data, style, styles)` are kept. **Behaviour change with Makie**: the style of a series now wins over a keyword of the call. A case layer that keeps its defaults in `style` (CTModels ≤ 0.21.3) sees `plot(sol; linewidth=3)` ignored with both backends until it moves them to `defaults`.

## [0.30.15] - 2026-11-24

### ✨ New Features

- **Constrained Hamiltonians** ([CTModels#536](https://github.com/control-toolbox/CTModels.jl/issues/536)):
  - `Data.ConstrainedPseudoHamiltonian` is the pseudo-Hamiltonian `H(t, x, p, u, μ, v) = H̃ + μ·g` of the maximum principle for a problem with path constraints, with the multiplier `μ` as an explicit argument, like the control. Its abstract supertype is `Data.AbstractConstrainedPseudoHamiltonian`.
  - `Data.freeze_multiplier(H, μ)` returns the `PseudoHamiltonian` at a fixed value of `μ`. Its gradients are the partial derivatives of the maximum principle, at fixed control and multiplier.
  - `Data.ComposedConstrainedHamiltonian(H, law, μ)` eliminates the control and the multiplier, both in feedback form: `h(t, x, p, v) = H(t, x, p, u(·), μ(·), v)`. Its gradients are the total derivatives. The new getter `Data.multiplier` returns its multiplier.
- **`Data.hamiltonian`** is a generic function with no method in CTBase. It is the counterpart of `Data.pseudo_hamiltonian`, so that the packages that build Hamiltonians (CTModels, CTFlows) extend one function each.
- **Public trait joins** ([#666](https://github.com/control-toolbox/CTBase.jl/issues/666)): `Traits.join_time_dependence` and `Traits.join_variable_dependence` join one or more trait values: `Autonomous` (respectively `Fixed`) only if all of them are. The composed types of `Data` use them, and the packages that compose objects (CTModels, CTFlows) can reuse them instead of re-implementing them.
- **`Data.AbstractConstrainedPseudoHamiltonian` is an extension point** ([#666](https://github.com/control-toolbox/CTBase.jl/issues/666)): `Data.freeze_multiplier` and `Data.ComposedConstrainedHamiltonian` accept any subtype that implements the natural and uniform calls, not only `Data.ConstrainedPseudoHamiltonian`.

### 🔄 Refactoring

- The private helpers `Data._join_td` and `Data._join_vd` are removed, replaced by the public trait joins ([#666](https://github.com/control-toolbox/CTBase.jl/issues/666)). See [BREAKING.md](BREAKING.md).

### 🧪 Testing

- The code-quality meta test loads `Mooncake` before checking the extensions, so `CTBaseMooncake` is checked when `suite/meta` runs alone, not only when `suite/extensions` happens to run first.

### 📚 Documentation

- The Data guide has sections on `ConstrainedPseudoHamiltonian` and `ComposedConstrainedHamiltonian`, with how to extend `AbstractConstrainedPseudoHamiltonian`. The Differentiation guide explains the partial and total derivatives of a constrained Hamiltonian.
- The Traits guide has a section on joining traits.
- Every table column states its alignment (`:---` text, `---:` numbers): a bare `---` was rendered right-aligned. Fixed in the guides, the docstrings, `README.md`, `AGENTS.md` and the table emitted by the coverage report; a meta test guards it (`SITE19`, [#656](https://github.com/control-toolbox/CTBase.jl/issues/656)).
- ct-conventions pinned at `v0.15.0` in `AGENTS.md`.
- The badge table of `README.md`, regenerated by the `Update README` workflow, states its column alignment (`SITE19`). The generator is fixed in [CTActions#180](https://github.com/control-toolbox/CTActions/pull/180).

### ✅ Compatibility

- **No breaking changes**: every addition is new API, the signatures of `freeze_multiplier` and `ComposedConstrainedHamiltonian` are only widened, the removed helpers were private, and the test change does not touch the package. See [BREAKING.md](BREAKING.md).

## [0.30.14] - 2026-11-15

### ✨ New Features

- **`CTBase.Plotting.COLORS`**: concrete colours (`bound`, `time`, `phase_label`), the same in every backend, for the elements drawn around the data. A colour given as an integer is an index into the palette of a backend, and the palettes differ: the case layers should use these instead
  ([#657](https://github.com/control-toolbox/CTBase.jl/issues/657)).

### 🐛 Bug Fixes

- **Plots backend: the k-th curve of an overlay has the same colour in every subplot.** The decorations (bounds, time lines) were primary series, so each one advanced the automatic colour of its subplot: a curve overlaid with `render!` took a different colour in a subplot with bounds and in one without. They are now secondary series (`primary=false`)
  ([#657](https://github.com/control-toolbox/CTBase.jl/issues/657)).
- **Plots backend: `color=` and the other aliases of Plots reach the series.** `_partition_user` knew only the canonical names of `Plots.attributes(:Series)`: `color`, `c`, `lw`, `ls`, … were taken for subplot attributes and had no effect. It now also uses `Plots.aliases`
  ([#657](https://github.com/control-toolbox/CTBase.jl/issues/657)).
- **Plots backend: the user's `left_margin`, `bottom_margin` and `margin` are honoured.** The renderer applied its 5 mm defaults after them. The defaults now apply only where the user gives none
  ([#657](https://github.com/control-toolbox/CTBase.jl/issues/657)).

### 📚 Documentation

- Documentation previews now deploy only when requested with the
  `documentation push preview` label ([#648](https://github.com/control-toolbox/CTBase.jl/issues/648)).
- ct-conventions pinned at `v0.13.0` and ct-agents at `v0.5.0` in `AGENTS.md`; the `Release` workflow of CTActions is called from `.github/workflows/Release.yml`.
- ct-conventions pinned at `v0.14.0` in `AGENTS.md`; the header of `docs/make.jl` and `docs/README.md` give the docs build command `julia --project=docs docs/make.jl`, the command of CI, instead of `--project=.`, which let the root environment shadow `docs/` (`SITE18`, [ct-conventions#63](https://github.com/control-toolbox/ct-conventions/issues/63)).

### ✅ Compatibility

- **No breaking changes.** The colours of an overlay, the aliases and the margins now do what the documentation said; a script that relied on the old behaviour (a margin overwritten, `color=` ignored) renders differently, which is the fix. See [BREAKING.md](BREAKING.md).

## [0.30.13] - 2026-10-21

### 🐛 Bug Fixes

- Gradients with `AutoMooncake` at a **view of a host array** are now arrays. Mooncake
  returns a structural `Mooncake.Tangent` (fields `parent`, `indices`, …) for a `SubArray`,
  even with `friendly_tangents=true`
  ([chalk-lab/Mooncake.jl#1294](https://github.com/chalk-lab/Mooncake.jl/issues/1294)), so
  `hamiltonian_gradient` and the other entry points of `Differentiation` returned a value
  that could not be negated (a `MethodError` in the Hamiltonian right-hand sides of CTFlows,
  [CTFlows.jl#448](https://github.com/control-toolbox/CTFlows.jl/issues/448)). The new
  `CTBaseMooncake` extension materializes such views before the closures are built, by
  overloading the hook `Differentiation._materialize` for `ADTypes.AutoMooncake`; the other
  backends and the device arrays are unchanged.

### 📦 Dependencies

- `Mooncake` (0.5) is a new weak dependency, triggering the `CTBaseMooncake` extension, and a
  test dependency.

### 📚 Documentation

- ct-agents pinned at `v0.2.0` and ct-conventions at `v0.7.1` in `AGENTS.md`: the recipes (the
  release) are read from a git-ignored clone in `.ct-agents/` at that tag, not from `main`
  of ct-agents, and the proposal of a release states the versions applied. The clone of the
  conventions is now `.ct-conventions/` (it was `.conventions/`), like `.ct-agents/`.
- ct-agents pinned at `v0.3.0` in `AGENTS.md`: at the close of a release the agent runs
  `release.jl audit`, which checks the trail the release left.
- ct-conventions pinned at `v0.8.0` in `AGENTS.md`
  ([#634](https://github.com/control-toolbox/CTBase.jl/pull/634)).
- `docs/make.jl` appends the repository root to `LOAD_PATH` so that the `docs/` environment
  wins ([#633](https://github.com/control-toolbox/CTBase.jl/pull/633)).

### 🧪 Testing

- `Breakage.yml` no longer lists the packages to test: CTActions derives them from the
  `Project.toml` files of the organization (the packages that load CTBase in their `deps`,
  `weakdeps`, `extras` or test environment), so CTLie is tested too.

### ✅ Compatibility

- **No breaking changes**: a bug fix (gradients with `AutoMooncake` at a view of a host
  array), a new weak dependency (`Mooncake`), documentation and CI only. See
  [BREAKING.md](BREAKING.md).

## [0.30.12] - 2026-10-19

### 🐛 Bug Fixes

- `DevTools.test_extensions_quality` no longer throws on a package that defines a `Union`
  alias: `_owned_symbols` skips the alias, whose members are collected on their own
  ([#619](https://github.com/control-toolbox/CTBase.jl/issues/619),
  [#620](https://github.com/control-toolbox/CTBase.jl/pull/620)).

### 📚 Documentation

- ct-conventions pinned at `v0.7.0` in `AGENTS.md`: the release rules `REL1`–`REL7` in the
  index, and a *Recurring tasks* section pointing to the release recipe of ct-agents.

### 🧪 Testing

- Release workflows: `ReleaseGate.yml` (the gate of a release PR, `REL1`–`REL7`) and
  `ReleaseTag.yml` (tag and GitHub release of a merged release PR) call CTActions;
  `Breakage.yml` moves to `breakage-suite.yml` (one report, the `REL1` check of a release
  PR) and also runs on push to `main`; `Documentation.yml` accepts `workflow_dispatch`.

### ✅ Compatibility

- **No breaking changes**: a bug fix, documentation and CI only. See
  [BREAKING.md](BREAKING.md).

## [0.30.11] - 2026-10-18

### ✨ New Features

- `DevTools.test_extensions_quality(pkg; allowed_piracies=Dict())`, provided by the new
  `CTBaseAqua` extension (triggers `Aqua` and `Test`)
  ([#615](https://github.com/control-toolbox/CTBase.jl/issues/615),
  ct-conventions `TST8`). `Aqua.test_all` never inspects an extension, so for each entry of
  the `[extensions]` table of `pkg` the helper asserts that the extension is loaded, fails
  on any pirated method (every function and type of `pkg` being treated as owned) and on
  any ambiguity. Piracy needed by design is listed per extension as
  `signature => reason`; an entry that is no longer pirated fails too. CTBase calls it
  from `test/suite/meta/test_code_quality.jl`; its six extensions are clean.
- `Plotting.Annotation`, a text drawn in a cell, e.g. the label of a phase
  ([#612](https://github.com/control-toolbox/CTBase.jl/issues/612)). Its abscissa is a
  data coordinate and its ordinate is relative to the y-axis range (`0` bottom, `1` top,
  default `0.92`), so the text keeps its place whatever the data. It is a
  `Plotting.Decoration`, like `HLine` and `VLine`. `Plotting.lower` takes an
  `annotations` keyword that attaches them to the top cell of a panel. Both backends draw
  them: Plots places the text once the y-range of the subplot is set, and Makie makes it
  follow the axis limits. A cell holding annotations gets 20 % of room above its data when
  its y-limits are automatic, so that the texts do not cover the curves. The default font
  size, `Plotting._ANNOTATION_FONT_SIZE`, is shared by both backends.
- Case-layer building blocks for trajectories made of phases
  ([#612](https://github.com/control-toolbox/CTBase.jl/issues/612)), shared by the plots
  of CTModels and CTFlows: `Plotting.splice_jumps` inserts the left and right limits at
  the switching times into the samples of a panel (a jump is drawn as a vertical
  segment), `Plotting.switching_vlines` returns the lines at the switching times, and
  `Plotting.phase_annotations` the labels of the phases (none for an empty label).
  `splice_jumps(...; connect=false)` breaks the curve between the two limits (a row of
  `NaN`) instead of drawing the vertical segment.
- `Plotting.AbstractDecoration`, the abstract type of `HLine`, `VLine` and `Annotation`:
  another package can add a decoration with a subtype and a drawing method per backend (a
  backend without one throws `NotImplemented`). `Plotting.Decoration`, formerly the union
  of the decoration types, is kept as an alias.

### 🐛 Bug Fixes

- `Interpolation`: `searchsortedlast(x, t)` is asserted `::Int` in the `Linear` and
  `Constant` call methods, so that JET no longer reports `+(::IntSemiToken, ::Int)` as soon
  as `DataStructures` is loaded (its `SortedDict` method of `searchsortedlast`). The
  code-quality test no longer depends on which extensions are loaded.

### ✅ Compatibility

- **No breaking changes**: additive plotting API and developer helper
  (`DevTools.test_extensions_quality`); `Plotting.Decoration` stays available as
  an alias of `Plotting.AbstractDecoration`, and `lower` gains optional keywords only. See
  [BREAKING.md](BREAKING.md).

## [0.30.10] - 2026-10-15

### ✨ New Features

- Documentation helpers in `DevTools`, implemented by the `DocumenterReference` extension
  (ct-conventions `SITE15`, `SITE16`, [#607](https://github.com/control-toolbox/CTBase.jl/pull/607)),
  moved from CTSolvers' `docs/noext.jl` and `docs/doclogs.jl` so that every package can use
  them:
  - `repl_without_extensions(package, codes...)` renders, like an `@repl` block, the
    error raised in a fresh Julia process where only `package` is loaded. An `@repl` block
    cannot show it, because `make.jl` loads every extension. The build fails if the last
    snippet no longer throws.
  - `warnings_without_paths(f; show=false)` prints the warnings of `f()` without the
    source path of the build machine.

### 🐛 Bug Fixes

- `Pkg.add("CTBase")` failed on Julia 1.10 (`GitError: cannot get submodules without a
  working tree`): the package tree contained a git submodule, `.conventions/`. It is now a
  git-ignored local clone of ct-conventions at the tag pinned in `AGENTS.md`; nothing
  changes for users of the package ([#601](https://github.com/control-toolbox/CTBase.jl/pull/601)).

### 📚 Documentation

- Documented `DevTools.repl_without_extensions` and `DevTools.warnings_without_paths` in the
  API documentation guide ([#607](https://github.com/control-toolbox/CTBase.jl/pull/607)).
- ct-conventions is pinned in `.conventions/` at `v0.4.0`
  ([#599](https://github.com/control-toolbox/CTBase.jl/pull/599),
  [#605](https://github.com/control-toolbox/CTBase.jl/pull/605)), adding `GEN2` (unified
  `.markdownlint.json` configuration), `SITE14` (exact versions in `docs/package.json`,
  [#598](https://github.com/control-toolbox/CTBase.jl/pull/598)), and `SITE15`–`SITE16`
  (documentation helpers).
- Documentation preview CI workflows: gated PR preview pushes behind a label
  ([#604](https://github.com/control-toolbox/CTBase.jl/pull/604)) and added cleanup of
  closed PR previews from `gh-pages`
  ([#606](https://github.com/control-toolbox/CTBase.jl/pull/606)).

### 📦 Dependencies

- Extended `DocStringExtensions` compatibility to `0.9, 0.10`
  ([#603](https://github.com/control-toolbox/CTBase.jl/pull/603)).

### ✅ Compatibility

- **No breaking changes**: additive `DevTools` documentation helpers and
  `DocStringExtensions` `0.10` compatibility only. See [BREAKING.md](BREAKING.md).

## [0.30.9] - 2026-10-13

### 🐛 Bug Fixes

- `Traits.TimeDependence` now subtypes `Traits.AbstractTrait`, like every other trait
  family (#586). Only a supertype is added; no existing `<:` relation changes.

### 📚 Documentation

- The Handbook is now [ct-conventions](https://github.com/control-toolbox/ct-conventions),
  pinned in `.conventions/` at v0.2.0; `AGENTS.md` cites rules by identifier and no longer
  summarizes them. References in `docs/make.jl` and the Color System guide follow.
- Color System guide: the "Documenting Colored Output" section is replaced by a pointer to
  `docs/README.md` and the Handbook, which hold the single copy of the `@repl`/`@ansi` rule (#588).
- Documentation audit and refresh: the Differentiation guide documents `check_backend`
  and the missing-AD-package `ExtensionError` (0.30.8); the Plotting guide documents the
  `title`/`xlabel`/`ylabel` resolution on the IR (0.30.7); the Orchestration guide covers
  parameter-aware routing (0.30.6); `PseudoHamiltonianVectorField` and
  `Strategies.default_parameter` / `available_parameters` are documented.
- Wrong examples fixed (`aliases` as a `Vector`, `ArgumentError` validator), one-dimensional
  variables and controls shown as scalars, every path qualified (`CTBase.Submodule.symbol`,
  `using X: X`), outdated CI snippets replaced by a pointer to the centralized workflows.
- API reference: `Options/not_stored.jl` and `Plotting/labels.jl` now included; missing
  docstring of `Orchestration._type_from_resolved_id` added.

### ✅ Compatibility

- **No breaking changes**: `Traits.TimeDependence` only gains the common
  `Traits.AbstractTrait` supertype; no existing `<:` relation changes. The remaining
  changes are documentation, docstrings and doc-only scripts. No migration required.

## [0.30.8] - 2026-10-11

### ✨ Features

- **Structured error when the package of an AD backend is not loaded**
  ([CTFlows#436](https://github.com/control-toolbox/CTFlows.jl/issues/436)): the
  gradient methods of the `CTBaseDifferentiationInterface` extension (and the new
  `Differentiation.check_backend(backend)`, callable to fail early) throw a
  `CTBase.Exceptions.ExtensionError` naming the package (`Missing Mooncake`,
  `Hint: using Mooncake`) instead of a raw `MethodError` from
  DifferentiationInterface.jl (`_prepare_pullback_aux`, `_prepare_pushforward_aux`),
  e.g. `AutoMooncake()` without `using Mooncake`, or the default `AutoForwardDiff()`
  without `using ForwardDiff`. Sparse and second-order backends are checked through
  their inner backends. The check is a compile-time constant for a concrete backend:
  no allocation on the hot path (guarded in `test_performance.jl`).

### ✅ Compatibility

- **No breaking changes**: one new exported function, `Differentiation.check_backend`;
  a call that used to fail with a `MethodError` now fails with an `ExtensionError`.

## [0.30.7] - 2026-10-10

### 🐛 Bug Fixes

- `plot`/`render` no longer drop `title`, `xlabel` and `ylabel` silently
  ([#569](https://github.com/control-toolbox/CTBase.jl/issues/569)), in both the
  Plots and Makie backends: `xlabel` replaces the x label of the cells that carry
  one, `title` replaces the overall figure title, and `ylabel` (one name per
  component) is ignored with a warning. The Plots renderer also warns about the
  renderer-owned `subplot`, `titlefont` and `guidefontsize` keywords.
  `render!` (the overlay behind `plot!`) leaves the axes untouched, so it warns that
  `title`, `xlabel` and `ylabel` are ignored.

### ✅ Compatibility

- `xlabel` and `title` keywords that were previously ignored now take effect.
  **No breaking changes**: no public signature, type, or name changes.

### 📚 Documentation

- Require DocumenterVitepress 0.3.5 for ANSI `@repl` support and document the
  `@repl`, `@example` and `@ansi` roles in the color-system guide
  ([#576](https://github.com/control-toolbox/CTBase.jl/pull/576)).

### ⚙️ Internal / CI

- Aligned the CI workflow with OptimalControl.jl: job renamed `test-cpu-github`,
  explicit `runner_type: 'github'`, and trigger label renamed from `run ci` to
  `run ci github-runner`. The CTBase-specific `test-selection-smoke` job is kept
  ([#575](https://github.com/control-toolbox/CTBase.jl/pull/575)).

## [0.30.6] - 2026-10-09

### 🐛 Bug Fixes

- Fixed parameter-aware option routing for parameterized strategies such as
  `MadNLP{GPU}` ([#565](https://github.com/control-toolbox/CTBase.jl/issues/565)).
  Routing metadata, aliases, suggestions, and ambiguous-option errors now use the
  parameter selected in the method tuple.

### 🧪 Tests

- Added CPU/GPU non-regression coverage for parameterized option routing,
  including mixed parameterized and non-parameterized strategy families.
- Corrected the coverage post-processing fixture to use Julia's raw `.cov` format.

### ✅ Compatibility

- **No breaking changes**: this release corrects option metadata routing and
  improves diagnostics without changing public method signatures.

## [0.30.5] - 2026-09-08

### ⚙️ Internal / CI

- Added the `AIHello` workflow to exercise the generic AI agent workflow and its
  task-input handling.
- Updated the AI agent workflows to use the merged generic project prompt and
  workflow configuration.

### ✅ Compatibility

- **No breaking changes**: this release only updates CI and development workflows;
  the Julia API and runtime behaviour are unchanged.

## [0.30.4-beta] - unreleased

### 🐛 Bug Fixes

**`Descriptions.complete` — `Available` stays exhaustive, the hint carries its own list**
([#557](https://github.com/control-toolbox/CTBase.jl/issues/557), follow-up to
[#553](https://github.com/control-toolbox/CTBase.jl/issues/553)).

- `candidates` is again always the **catalog** — every entry, or the first `max_show`
  followed by the `… and N more` marker. 0.30.3-beta routed the similarity-filtered
  matches into that field, which the display layer labels `Available`, so a 12-entry
  catalog was reported as holding 5 descriptions with nothing saying so.
- The `"Try one of the closest matches:"` hint now **lists those matches** on its own
  lines instead of ending on a colon. The exception renderer already supported
  multi-line values, so no display change was needed.
- Side effect worth noting: the truncation marker added in 0.30.3-beta was until now
  unreachable in practice. It is produced from `all_candidates`, which was discarded
  whenever similar descriptions existed — and `_find_similar_descriptions` returns
  empty only when the request shares no symbol with any description. The marker could
  therefore only appear for a catalog above `max_show` *and* a wholly unknown request.
  It now renders on every path.

Also updated the `complete` docstring, whose example still showed a message format
several releases old.

### 🧪 Tests

- New non-regression testset for #557: `candidates` exhaustive on the small-catalog
  path, marker present on the branch 0.30.3-beta could not reach (catalog > `max_show`
  *with* similar matches), hint self-contained, and an end-to-end check that the
  rendered message shows the matches after the `Hint` label.
- Corrected the #553 testset, which asserted the behaviour this release fixes
  (`candidates` equal to the closest matches).

### ✅ Compatibility

- **No breaking changes**: error-message content only. `complete`'s resolution
  behaviour, signatures, return values and the `AmbiguousDescription` fields are
  unchanged. Code that reads `e.candidates` expecting the catalog gets the catalog
  again; code that reads `e.suggestion` gets a multi-line string where it previously
  got one line. No migration required.

## [0.30.3-beta] - unreleased

### 🐛 Bug Fixes

**`Descriptions.complete` — truncation marker and closest-matches hint** ([#553](https://github.com/control-toolbox/CTBase.jl/issues/553)).

- The candidate list is no longer silently head-truncated: when the catalog has more
  descriptions than `max_show`, a `… and N more` line is appended so the `Available`
  list is not mistaken for exhaustive.
- The `"Try one of the closest matches:"` hint now actually lists the closest matching
  descriptions — previously the computed matches were discarded and the hint was empty.
- The number of candidates shown in error output was raised from 10 to 20.

Both are display-only corrections; the resolution logic of `complete` is unchanged.

### ✅ Compatibility

- **No breaking changes**: only error-message display and the shown-candidate ceiling
  changed; `complete`'s resolution behaviour, signatures, and return values are
  unchanged. No migration required.

## [0.30.2-beta] - unreleased

### 📚 Documentation

- **`Strategies.parameter` cross-references**: split the docstrings for the
  one-argument and two-argument `parameter` methods so their generated API
  anchors can be resolved independently by downstream documentation.

### ✅ Compatibility

- **No breaking changes**: documentation and generated API anchors only; no
  public signature, behavior, type, or name changed. No migration required.

## [0.30.1-beta] - unreleased

### ✨ Added

- **Makie plotting backend — parity with the Plots backend**:
  `CTBase.Plotting.MakieBackend` is now at feature parity with
  `CTBase.Plotting.PlotsBackend`
  ([CTModels#408](https://github.com/control-toolbox/CTModels.jl/issues/408)). The
  `CTBaseMakie` extension now handles:
  - **`Plotting.render!`** — overlay onto an existing `Makie.Figure`, targeting axes
    by deterministic leaf order; an empty target figure is filled as if by `render`
    (shared `_render_into!` helper). Previously threw `NotImplemented`.
  - **`HLine` / `VLine` decorations** — drawn via `Makie.hlines!` / `Makie.vlines!`
    with style translation (box bounds, initial/final-time markers).
  - **`seriestype` dispatch** — `:steppost` → `Makie.stairs!(…; step=:post)`,
    `:scatter` → `Makie.scatter!`, `:path` → `Makie.lines!`. Constant-interpolation
    controls now render as steps instead of lines.
  - **`z_order`** — series drawn back-to-front with the same ranking as the Plots
    backend.
  - **User keyword arguments** — `render` / `render!` now forward axis attributes
    (`legend`, `ylims`, grid / scale / ticks) to every cell, not only series
    attributes. Makie exposes no `Plots.attributes(:Series)` analogue, so the
    series-vs-axis split uses curated whitelists and drops unrecognised keys.

### 🔧 Fixed

- **`:split` layout: a user `label=` now shows the legend** (both the Plots and
  Makie backends). A `:split` cell keeps its legend off by default; passing a
  `label=` keyword — or an IR series label — now turns it back on so overlaid
  solutions can be told apart. Previously the label was accepted but never visible.

### 📚 Documentation

- The plotting guide names both backends in the architecture overview and the
  "no backend loaded" note, and gains a **"User Attributes: Series vs Axis"**
  section describing the per-backend keyword-argument split. `CairoMakie` is added
  to the docs build and the guide renders an executed Makie example.

### ✅ Compatibility

- **No breaking changes**: `MakieBackend` methods that previously threw
  `NotImplemented` now succeed; nothing is removed or renamed. The `:split` +
  `label=` legend change is a bug fix — rendered output differs only for a call
  that already passed `label=`. See
  [`BREAKING.md`](BREAKING.md) → *Non-breaking note (0.30.1-beta)*.

## [0.30.0-beta] - 2026-08-27

### ✨ Added

- **Makie plotting backend (proof of concept)**: new `CTBase.Plotting.MakieBackend`
  type and `CTBaseMakie` weak-dependency extension (trigger: `Makie`). It renders
  the backend-agnostic plotting IR into a `Makie.Figure`, mapping the weighted
  `HBox`/`VBox` layout tree onto nested `Makie.GridLayout`s. Part of the plot-engine
  roadmap ([CTModels#366](https://github.com/control-toolbox/CTModels.jl/issues/366)).
  - Scope: `render` only, for the common figure shapes. Not yet handled (tracked in
    a parity follow-up): `render!` (overlay, throws `NotImplemented`), reference-line
    decorations (`HLine`/`VLine`), `:steppost`/`:scatter` series types (every series
    is drawn with `lines!`), and `z_order`.
  - The no-backend fallback of `render`/`render!` now reports the backend-specific
    weak dependency (`:Makie` for `MakieBackend`, `:Plots` otherwise).

### ✅ Compatibility

- **No breaking changes**: `PlotsBackend` rendering, `default_backend()` and all
  public signatures are unchanged. `MakieBackend` and the `CTBaseMakie` extension
  are purely additive.

## [0.29.3] - 2026-08-01

### 📚 Documentation

- **Extensible references**: switched documentation cross-references to use
  `InterLinks`, improving references to symbols provided by extensions.

### ✅ Compatibility

- **No breaking changes**: documentation and CI configuration updates only.

## [0.29.2] - 2026-07-31

### ✨ Added

- **TestRunner**: added the `excluded_tests` keyword to
  `CTBase.DevTools.run_tests`. Tests can be excluded by symbol, path, directory,
  or glob pattern after `available_tests` or auto-discovery and before command-line
  selections.

### ✅ Compatibility

- **No breaking changes**: `excluded_tests` is an additive optional keyword.
  Existing calls keep their previous behavior.

## [0.29.1] - 2026-07-30

### 🛠 Internal Fixes

#### **Codebase-wide** — `using`, never `import` (Handbook tenet 2)

- Replaced every `import` statement with the qualified `using` form
  (`using Pkg: Pkg` instead of `import Pkg`) across all source files,
  extensions, and tests — 174 files touched. Enforces the control-toolbox
  Handbook convention uniformly. No public API, type, or signature changes.
- Fixes control-toolbox/CTBase.jl#528.

#### **Core / Options / Data** — `NotProvidedType` import fix for Julia 1.10 JET

- `using ..Core: Core` caused `UndefVarError: NotProvidedType not defined`
  on Julia 1.10 JET because the name `Core` clashes with the stdlib `Core`
  module in type annotations. Fixed by importing `NotProvided` and
  `NotProvidedType` directly from `Core` and using them without the
  `Core.` prefix in code. No public API change.
- Fixes control-toolbox/CTBase.jl#530.

#### **Strategies** — docstring example function names corrected

- `option_is_user`, `option_is_default`, `option_is_computed` docstring
  examples now reference the correct function names. No code change.

### 📚 Documentation

- `AGENTS.md`: fixed import convention wording and added missing Handbook
  tenets.
- Guide pages: switched `import` submodule examples to `using` form for
  consistency with the new convention.
- **Cross-references**: all `@ref` links in source docstrings, extensions,
  and guide pages qualified with full `` [`CTBase.Module.symbol`](@ref) ``
  form per Handbook convention (~90 references across 21 files). Resolves
  Documenter warnings and Vitepress dead link errors.

### ✅ Compatibility

- **No breaking changes**: internal style enforcement and documentation
  fixes only. See [BREAKING.md](BREAKING.md).

## [0.29.0] - 2026-07-30

First stable (non-beta) release since 0.18.8. Consolidates all beta
releases from 0.18.9-beta through 0.28.9-beta. See the per-version
entries below for full details; this section lists only the breaking
changes and the compat bump.

### 💥 Breaking Changes (since 0.18.8)

- **`Data`: `OpenLoop` is unconditionally non-autonomous** —
  `is_autonomous` is no longer a real construction choice for
  `OpenLoop`; the natural call is always `u(t)`. (0.28.9-beta, #515)
- **`Strategies`: `get_parameter_type` removed; `parameter` contract
  method added; `_default_parameter` renamed to `default_parameter`.**
  (0.28.0-beta)
- **`Interpolation`: `LinearInterpolant` / `ConstantInterpolant` aliases
  removed.** Use `Interpolant{Linear}` / `Interpolant{Constant}`. (0.27.5-beta)
- **`Core`: `NotProvided` / `NotProvidedType` removed from
  `CTBase.Options`.** Now only in `CTBase.Core`. (0.25.0-beta)

See [BREAKING.md](BREAKING.md) for full migration notes.

### 🔧 Compat

- **JET**: compat bumped to `0.9, 0.11, 0.12` (in both `Project.toml`
  and `docs/Project.toml`).

### 📚 Highlights (non-breaking, since 0.18.8)

- `Data` module: `VectorField`, `Hamiltonian`, `HamiltonianVectorField`,
  `PseudoHamiltonian`, `ControlLaw`, `PathConstraint`, `Multiplier`,
  `ControlledVectorField`, `ComposedVectorField`, `ComposedHamiltonian`,
  `PseudoHamiltonianVectorField` (0.23.0-beta → 0.28.5-beta)
- `Traits` module: `TimeDependence`, `VariableDependence`,
  `Mutability`, `Mode`, `Dynamics`, `AD`, `VariableCostate`,
  `ControlDependence`, `Feedback`, `ConstraintKind` (0.22.0-beta → 0.26.1-beta)
- `Differentiation` module: AD backend infrastructure, `DifferentiationInterface`
  parameterized on `CPU`/`GPU`, GPU default `AutoMooncake()` (0.24.0-beta → 0.28.2-beta)
- `Strategies` module: `Base.merge` for `StrategyRegistry`, non-throwing
  `parameter(T, default)`, `describe` fix for 3+ type parameters (0.28.8-beta)
- `Plotting` module: generic, backend-agnostic plotting engine (0.27.0-beta)
- `Interpolation` module: `ctinterpolate`, `ctinterpolate_constant` (0.19.0-beta)
- `DevTools` (formerly `Extensions`): `TestRunner` with Windows path fix,
  colorblind-friendly progress bar, configurable display (0.18.10-beta → 0.28.7-beta)
- Performance tooling: JET static analysis, hot-path regression guards (0.27.7-beta)

## [0.28.9-beta] - 2026-07-30

### 💥 Breaking Changes

#### **`Data`** — `OpenLoop` is unconditionally non-autonomous; `is_autonomous` is no longer a real choice

- **`OpenLoop`'s natural call is now always `u(t)`** (or `u(t, v)` with
  `is_variable=true`). Previously the default (`is_autonomous=true`) built a
  **zero-argument** `u()` law, so `OpenLoop(t -> 0.0)` silently constructed a
  law that only failed with a bare `MethodError` when a flow was later
  integrated — not at construction.
- Maintainer feedback on the issue settled the design question: autonomy is a
  property of the **OCP**, not of the control — an open-loop control for an
  autonomous OCP can still depend on time. `OpenLoop`'s `TimeDependence` is
  therefore fixed to `Traits.NonAutonomous`. The trait itself is **not**
  hidden: `Traits.time_dependence`/`Traits.is_autonomous` on an `OpenLoop`
  control law still answer normally — always `NonAutonomous`/`false` — only
  the construction-time *choice* is removed.
- **`is_autonomous` kept as a misuse detector**: `OpenLoop(f; is_autonomous, is_variable)`
  still accepts the keyword, now defaulting to the `CTBase.Core.NotProvided`
  sentinel. Passing it explicitly (`true` or `false`) emits an `@warn`
  explaining that, unlike `ClosedLoop`/`DynClosedLoop`, an open-loop control
  always depends on time — the value has no effect on the constructed law.
- **`ControlLaw(f, Traits.OpenLoopFeedback, Traits.Autonomous, VD)`** (the
  low-level typed constructor) now raises `Exceptions.IncorrectArgument`
  instead of silently building a law with no matching call method.
- `Base.show` for `OpenLoop` control laws drops the now-meaningless
  time-dependence label from the header (`ClosedLoop`/`DynClosedLoop`
  displays are unchanged).
- Fixes control-toolbox/CTBase.jl#515.

**Migration**:

```julia
# Before — the zero-argument default was the trap; this was the only
# correct spelling for a genuinely time-dependent open-loop control
Flow(ocp, OpenLoop(t -> 0.0; is_autonomous=false))

# After — OpenLoop always takes t, is_autonomous is not needed (and warns
# if passed)
Flow(ocp, OpenLoop(t -> 0.0))
```

### 🧪 Testing

- Full suite green: **4964/4964**.

### ⚠️ Compatibility

- **Breaking change**: see [BREAKING.md](BREAKING.md) for the full
  migration note. Downstream packages constructing `OpenLoop` with a
  zero-argument closure (e.g. `OpenLoop(() -> constant)`) must switch to a
  one-argument closure (`OpenLoop(t -> constant)`).

## [0.28.8-beta] - 2026-07-29

### 🐛 Bug Fixes

#### **Strategies** — `describe(id, registry)` threw `FieldError` for 3+ type-parameter strategies

- **`_strategy_base_name`** and **`_strategy_type_name`** (`Strategies/api/describe_registry.jl`)
  each peeled exactly one `UnionAll` layer before assuming a `DataType` sat underneath — true
  only when a strategy has exactly two total type parameters. With three or more (the first
  strategy in the ecosystem to cross that line is `CTSolvers.Integrators.SciML`, four
  parameters), `describe(:sciml, registry)` threw `FieldError`, and because the
  parameter-introspection branch walks every strategy in a registry, so did
  `describe(:cpu, registry)` / `describe(:gpu, registry)` on any registry containing it (e.g.
  `CTFlows`' flow registry).
- `_strategy_base_name(::UnionAll)` is removed — the existing `nameof`-based `::Type` fallback
  already handles any depth correctly. `_strategy_type_name(::UnionAll)` now peels every
  `UnionAll` layer instead of exactly one.
- **`create_registry` now validates that a strategy's parameter binds to its first declared
  type parameter** (every `Strategies.parameter` implementation in the ecosystem reads slot
  1), raising a clear `Exceptions.IncorrectArgument` instead of a bare `TypeError` or a
  misleading `NotImplemented` for a strategy that declared its parameter in the wrong slot.
- Fixes control-toolbox/CTBase.jl#516.

### ✨ New Features

#### **Strategies** — `Base.merge` for `StrategyRegistry`, with cross-registry validation

- **`Base.merge(a::StrategyRegistry, b::StrategyRegistry...)`** combines two or more
  independently-built registries — the case downstream packages hit when they hold both their
  own solve registry and, say, `CTFlows.Flows.flow_registry()` and want a single introspection
  entry point. Previously the only way to combine them was to reach into the struct and
  raw-`merge` the internal `Dict`s directly, which skipped every validation `create_registry`
  enforces within one call.
- Validates, across **all** input registries: every strategy `id()` is unique; a parameter
  `id()` shared by more than one input resolves to the same parameter type in each; no `id()`
  is used as a strategy ID in one registry and a parameter ID in another. Any violation raises
  `Exceptions.IncorrectArgument`.
- When the same family is registered in more than one input, their strategy lists are
  **unioned** (still subject to the checks above) rather than rejected — this is what lets a
  downstream package extend a family across two independently-built registries, not just
  combine registries with disjoint families.
- Extends `Base.merge` rather than introducing an exported `Strategies.merge`, avoiding the
  namespace-shadowing problem that made downstream packages move away from `@reexport`
  (`CTSolvers.Integrators` already exports a `merge`).
- Fixes control-toolbox/CTBase.jl#517.

#### **Strategies** — non-throwing `parameter(T, default)` accessor

- **`Strategies.parameter(strategy_type, default)`**, the non-throwing counterpart to
  `parameter(strategy_type)` — the same relationship as `get(dict, key, default)` to
  `dict[key]`. `default` is only substituted when the underlying call throws
  `Exceptions.NotImplemented`; a strategy that legitimately implements `parameter` and returns
  `nothing` (the established, documented answer for "no parameter") still returns `nothing`,
  not `default`, and any other exception still propagates.
- Lets any caller walking an `AbstractStrategy` it did not author — and cannot guarantee
  implements the optional `parameter` contract — query it safely, instead of hand-rolling the
  `try/catch e; e isa NotImplemented || rethrow(); nothing end` idiom that `OptimalControl`
  currently duplicates in `helpers/print.jl`.
- Implemented as a single `get`-style 2-arg method rather than a keyword opt-out
  (`parameter(T; strict=false)`, the issue's other proposed shape): every currently-implemented
  strategy overrides `parameter` with its own plain 1-arg method declaring no keyword, so the
  keyword form would throw `MethodError: no keyword argument strict` for every strategy that
  already implements the contract correctly, and only work for the ones that don't.
- Fixes control-toolbox/CTBase.jl#518.

### 🧪 Testing

- 53 new tests across the three changes above: a parametric-arity matrix (1–4 type parameters)
  and a `describe(:cpu, registry)` blast-radius regression for #516; unit/integration/contract/
  error coverage for `merge`, including the boundary between "different strategies under a
  shared family" (unioned) and "same strategy id under a shared family" (still rejected) for
  #517; non-throwing/rethrow/passthrough coverage for `parameter(T, default)` for #518.
- Full suite green: **4962/4962**.

### ✅ Compatibility

- **No breaking changes**: one bug fix (strictly expands what `describe` can render without
  changing existing output) and two purely additive new methods (`Base.merge`, 2-arg
  `parameter`). `create_registry`'s new parameter-position validation only changes behavior for
  input that was already broken (a strategy parameter declared outside the first type-parameter
  slot). See [BREAKING.md](BREAKING.md).

## [0.28.7-beta] - 2026-07-27

### 🐛 Bug Fixes

#### **TestRunner** — test selection silently discovered 0 tests on Windows

- **`_collect_test_files_recursive`** (`ext/TestRunner/test_selection.jl`) now
  normalizes relative test file paths to forward slashes (`/`) regardless of
  platform. `relpath` returns OS-native separators, so on Windows it produced
  backslash-separated paths (e.g. `suite\core\test_core.jl`). Every
  glob-based selection in the extension — including the default
  `available_tests=("suite/*/test_*",)` used by `test/runtests.jl` — is
  written with forward slashes, so on Windows the glob never matched any
  candidate file, and `Pkg.test` silently ran and reported **0 tests** with
  exit code 0 instead of failing loudly.
- Fixes a false-green Windows CI run
  (control-toolbox/CTBase.jl#512) where "CTBase tests" reported "None" and
  passed.

### 🧪 Testing

- New unit test in `test_testrunner_selection.jl`:
  `_collect_test_files_recursive` returns forward-slash paths for nested
  directories, verified to contain no `\` characters.
- Fixed an existing unit test (`symbol resolution: shallowest match`) that
  compared against `joinpath("a", "test_x.jl")` (OS-native separator) — now
  compares against the literal `"a/test_x.jl"`, matching the normalized
  behavior.
- New CI-level regression guard: `.github/workflows/CI.yml` gained a
  `test-selection-smoke` job (matrix: `ubuntu-latest`, `windows-latest`)
  that dry-runs `Pkg.test` both with no selection and with a directory
  selection (`suite/data`), asserting a non-zero, correctly-scoped test
  count on both platforms.
- Re-enabled `macos-latest` and `ubuntu-latest` in the main CI matrix
  alongside `windows-latest` (previously commented out).
- Full suite green: **4909/4909**.

### ✅ Compatibility

- **No breaking changes**: internal path-handling fix in the `TestRunner`
  extension; no public API, type, or signature changes. See
  [BREAKING.md](BREAKING.md).

## [0.28.6-beta] - 2026-07-26

### 🐛 Bug Fixes

#### **Strategies** — display of parametric struct option values

- **`_display_value`** (`Strategies/display_formatting.jl`) now shortens
  **any** option value whose type is a parametric `struct` to just its
  type name, instead of special-casing the `:alg` option name. Previously,
  an option like `alg = Vern6()` (an `OrdinaryDiffEq` algorithm) displayed
  its entire type-parameterized `repr` (e.g.
  `Vern6{typeof(trivial_limiter!), typeof(trivial_limiter!),
  FastBroadcast.Serial, Val{true}}(...)`) in the `show` tree output,
  instead of just `Vern6`.
- The new rule is based on the value's type (`isstructtype(T) &&
  !isempty(T.parameters)`), not on the option's key name — `CTBase` has no
  built-in knowledge of `:alg` or any downstream package's option-naming
  convention. Standard containers (`AbstractArray`, `Tuple`, `NamedTuple`,
  `AbstractDict`) are excluded and keep displaying their full contents,
  since they are themselves parametric structs but their contents (not
  their type name) are the useful display.
- Fixes a latent bug in the previous key-based approach: an `:alg` option
  holding a simple `Symbol`/`String` value would have displayed the type
  name (`"Symbol"`) instead of the actual value.

### 🧪 Testing

- Added `_display_value` unit tests in `test_abstract_strategy.jl`
  covering: simple values (`Int`, `Float64`, `Symbol`, `String`, `Bool`,
  `Nothing`) unaffected, a parametric struct shortened to its type name,
  and standard containers (`Vector`, `Tuple`, `NamedTuple`, `Dict`)
  displayed in full.
- Added integration tests in `test_abstract_strategy.jl` and
  `test_strategy_options.jl` verifying that `show` (both the verbose
  `MIME"text/plain"` form and the compact form) shortens a
  `FakeParametricAlgorithm{A,B}` option value to its type name without
  leaking field values or type parameters.
- Full suite green: **4907/4907**

### ✅ Compatibility

- **No breaking changes**: purely a display fix; no API, type, or
  constructor changes. See [BREAKING.md](BREAKING.md).

## [0.28.5-beta] - 2026-07-24

### ✨ New Features

#### **PseudoHamiltonianVectorField**

- **New `PseudoHamiltonianVectorField` data type** in `CTBase.Data` for
  pseudo-Hamiltonian dynamics that have already been differentiated by
  hand, with an explicit control argument:
  - **Definition**: `h̃vf(t, x, p, u, v) = (ẋ, ṗ)` — the vector-field
    analogue of `PseudoHamiltonian`, the same way `HamiltonianVectorField`
    is the vector-field analogue of `Hamiltonian`
  - **Abstract supertype**: `AbstractPseudoHamiltonianVectorField{TD, VD,
    MD} <: AbstractVectorField{TD, VD, MD}` — a **sibling** of
    `AbstractHamiltonianVectorField`, not a subtype, mirroring the existing
    `AbstractPseudoHamiltonian`/`AbstractHamiltonian` sibling relationship;
    `dynamics_trait = HamiltonianDynamics`
  - **Both in-place and out-of-place**, mirroring `HamiltonianVectorField`
    exactly: mutability is auto-detected from the wrapped function's
    arity, or set explicitly via `is_inplace`
  - **Variable-costate support** (`dpv`) from the start via the
    `variable_costate` keyword, mirroring `HamiltonianVectorField`'s
    `variable_costate` kwarg
  - **Natural + uniform call signatures**: one natural arity per `(TD, VD,
    MD)` combination (one more than `HamiltonianVectorField`'s, for the
    extra `u`) and uniform `(t, x, p, u, v)` / in-place `(dx, dp, t, x, p,
    u, v)` calls
  - **No `hamiltonian(sys)` accessor** on the downstream system side
    (CTFlows.jl) — deliberate, matching `HamiltonianVectorFieldSystem`'s
    existing gap, since no scalar `H̃` is ever built

### 🧪 Testing

- Added `test/suite/data/test_abstract_pseudo_hamiltonian_vector_field.jl`:
  abstract-type definition, sibling (not subtype) check against
  `AbstractHamiltonianVectorField`, trait accessors, dynamics trait,
  Liskov substitution, exports (17 tests)
- Added `test/suite/data/test_pseudo_hamiltonian_vector_field.jl`:
  construction (all `TD`/`VD`/`MD` combinations), natural/uniform
  signatures, trait accessors, typed constructor, subtyping, `Base.show`,
  explicit `is_inplace`, ambiguous-arity `PreconditionError`,
  `variable_costate`/`dpv` behavior (92 tests)
- Full suite green: **4882/4882**

### 📚 Documentation

- Added the two new `Data/` source files to `docs/api_reference.jl`

### ✅ Compatibility

- **No breaking changes**: purely additive. Existing code unaffected. See
  [BREAKING.md](BREAKING.md).

## [0.28.4-beta] - 2026-07-23

### 🐛 Bug Fixes

#### **Strategies** — Tip line in `show` now shows parameterized type name

- **`Base.show(io, MIME"text/plain", strategy)`**: the Tip message now uses
  `display_name` (which includes the parameter, e.g.
  `DifferentiationInterface{GPU}`) instead of `type_name` (just
  `nameof(T)`). Previously, a parameterized strategy instance like
  `DifferentiationInterface{GPU}()` would display
  `Tip: use describe(DifferentiationInterface)` instead of
  `Tip: use describe(DifferentiationInterface{GPU})`.
- Added tests with a fake parameterized strategy to verify both the
  non-parameterized and parameterized cases.

## [0.28.3-beta] - 2026-07-22

### 🛠 Enhancements

#### **Differentiation** — `build_ad_backend` convenience factory removed

- **`build_ad_backend(; kwargs...)` removed** from the public API. It was a
  trivial one-line wrapper around `DifferentiationInterface(; kwargs...)`
  that added no value. Users now call `DifferentiationInterface(; kwargs...)`
  directly — same semantics, same keyword arguments.
- **No-arg `__ad_backend()` removed** (internal, not exported). The
  parameterized variants `__ad_backend(::Type{CPU})` and
  `__ad_backend(::Type{GPU})` are retained; they are the ones actually used
  by the device-aware `metadata` defaults.
- **`src/Differentiation/building.jl` deleted** — contained only
  `build_ad_backend`.
- **Documentation**: the "Building a backend" guide section now shows real
  `DifferentiationInterface()` constructions instead of the factory.

### 🧪 Testing

- Removed the `"Unit: build_ad_backend"` and `"Unit: __ad_backend default"`
  testsets from `test/suite/differentiation/test_ad_backend.jl`.
- `test_arg_placement.jl`: `_default_backend()` now calls
  `Differentiation.DifferentiationInterface()` directly.
- `test_differentiation_module.jl`: `:build_ad_backend` removed from
  `EXPORTED_FUNCTIONS`.

## [0.28.2-beta] - 2026-07-22

### 🛠 Enhancements

#### **Differentiation** — GPU default `ad_backend` swapped from `AutoZygote()` to `AutoMooncake()`

- **`__ad_backend(::Type{GPU})` now returns `ADTypes.AutoMooncake()`**, not
  `AutoZygote()`. Driven by roadmap-v4 §5 **phase 4e** (CTFlows PR #353), an
  H200 probe measuring every reverse-mode DI candidate end to end:
  `AutoMooncake` cleared the entire matrix, including the real `Flow(ocp)`
  Hamiltonian call on a `CuArray` with a numerically correct result.
  `AutoZygote` turned out to fail *unexpectedly* on a non-mutating
  `hamiltonian_gradient` device call (`KernelException`) — using the exact
  same Hamiltonian formula that succeeds through a different call shape
  elsewhere — meaning its device behaviour is call-context dependent rather
  than a stable pass/fail. `AutoZygote` remains selectable explicitly; it is
  simply no longer the default.
- **`describe(:di, registry)` now shows a GPU-specific message**: the
  `:ad_backend` option's `description` is P-dependent (new
  `_ad_backend_description(P)` in `differentiation_interface.jl`). The `GPU`
  variant explains that `AutoForwardDiff()` does not work there
  (scalar-indexes a `CuArray`) and that `AutoZygote()` is unreliable in some
  device call contexts — the `CPU` variant is unchanged.
- **No new dependency**: `ADTypes.AutoMooncake()` is a marker type from
  `ADTypes` (already a CTBase hard dep), same pattern as `AutoZygote()`
  before it — constructing it needs no `Mooncake` package loaded.

### 🧪 Testing

- `test/suite/differentiation/test_di_parameter.jl`: the GPU default
  assertions now check `AutoMooncake()`; new assertions pin the GPU-specific
  description text (mentions `AutoMooncake`/the ForwardDiff-on-GPU warning)
  and confirm the CPU description is unaffected.

## [0.28.1-beta] - 2026-07-19

### 🛠 Enhancements

#### **Differentiation** — `DifferentiationInterface` parameterized on the execution device (`{P<:Union{CPU,GPU}}`)

- **`DifferentiationInterface` gains a leading device parameter**,
  `DifferentiationInterface{P<:Union{CPU,GPU},O}`, along the `Exa`/`MadNLP`/
  `SciML{P}` pattern. This is **phase 1b** of the CTFlows GPU roadmap
  (roadmap-v4 §5, decision D2 = option a): it makes the default `ad_backend`
  device-aware so one global `:gpu` token can resolve both the `:di` and
  `:sciml` families in CTFlows (phase 2).
- **`DifferentiationInterface() ≡ DifferentiationInterface{CPU}`** — zero
  breakage for every current caller.
- **`parameter`/`default_parameter`** now implemented for
  `DifferentiationInterface`: `parameter` extracts `P` (overriding the
  `AbstractADBackend` family default of `nothing`); `default_parameter = CPU`.
  Parameterized `DifferentiationInterface{P}(...)` constructor + bare
  `DifferentiationInterface(...)` delegating through `default_parameter`.
- **Per-device `metadata`**: the `:ad_backend` default is `__ad_backend(P)`
  and is flagged **`computed=true`** (the default is derived from `P`, so
  `describe`/provenance report it as `:computed` rather than `:default`).
  Bare `metadata(DifferentiationInterface)` back-compat delegation retained.
- **`src/Differentiation/default.jl`**: `__ad_backend(::Type{CPU}) =
  AutoForwardDiff()`, `__ad_backend(::Type{GPU}) = AutoZygote()`; the no-arg
  `__ad_backend()` is kept (still `AutoForwardDiff()`).
- **No new dependency**: `ADTypes.AutoZygote()` is a marker type from `ADTypes`
  (already a CTBase hard dep); constructing it needs no Zygote loaded. Zygote
  is required only when a gradient is actually evaluated (user/test side).
- The `hamiltonian_gradient`/`variable_gradient` implementations in
  `ext/CTBaseDifferentiationInterface.jl` are untouched — they read
  `ad_backend(backend)` from the instance.

### 🧪 Testing

- **New `test/suite/differentiation/test_di_parameter.jl`**: Family-A
  contract tests — `parameter`/`default_parameter`/`id`, per-device
  `metadata` defaults + the `computed` flag, per-device construction (incl.
  resolved `ad_backend` and explicit override), bare-`metadata` delegation,
  and registry `[CPU, GPU]` + `extract_global_parameter_from_method`.
- Full suite green: **4754/4754**.

---

## [0.28.0-beta] - 2026-07-13

### 💥 Breaking Changes

#### **Strategy parameter contract** — `parameter` replaces `get_parameter_type`; `default_parameter` replaces `_default_parameter`

- **`get_parameter_type` removed** from the public API. It was a `@generated`
  function that extracted the type parameter from a strategy type by inspecting
  `T.parameters` — fragile, assumption-heavy, and leaky.
- **New `parameter(::Type{<:S})` contract method** added to `AbstractStrategy`.
  Every concrete strategy **must** implement it:
  - Non-parameterized: `Strategies.parameter(::Type{<:MyStrategy}) = nothing`
  - Parameterized: `Strategies.parameter(::Type{<:MyStrategy{P}}) where {P<:AbstractStrategyParameter} = P`
  The default stub throws `Exceptions.NotImplemented` so any strategy that
  forgets to implement it fails loudly at load time.
- **`_default_parameter` renamed to `default_parameter`** (public API). The
  leading underscore implied it was internal; it is part of the required
  parameterized-strategy contract and is now consistently named.
- **`parameter` and `default_parameter` are now exported** from `CTBase.Strategies`.
  `get_parameter_type` is no longer exported.
- **`AbstractADBackend`** (and all concrete AD backends) now implement
  `parameter(::Type{<:AbstractADBackend}) = nothing` explicitly.

**Migration** (downstream packages such as CTSolvers and CTDirect):

```julia
# Before
# (no explicit parameter method required)
Strategies._default_parameter(::Type{<:MadNLP}) = Strategies.CPU

# After
Strategies.parameter(::Type{<:MadNLP{P}}) where {P<:Strategies.AbstractStrategyParameter} = P
Strategies.default_parameter(::Type{<:MadNLP}) = Strategies.CPU
```

---

## [0.27.7-beta] - 2026-07-12

### 🛠 Enhancements

#### **Performance tooling** — JET static analysis, hot-path regression guards, and a methodology guide

- **`JET.jl` added as a test-only dependency**, and `JET.test_package` is now
  enabled for real in `test_code_quality.jl` alongside `Aqua` (it was
  previously commented out). CI now runs a whole-package correctness scan on
  every test run.
- **Two real bugs found by the first `JET.report_package` scan, both fixed**:
  - `_strategy_type_name(::UnionAll)` (`Strategies`) called `nameof(::TypeVar)`,
    which has no method — a latent `MethodError` for any strategy parameter
    type that is an uninstantiated generic. Fixed via `TypeVar`'s `.name`
    field. `test/suite/strategies/test_describe_registry.jl` added; there was
    previously zero test coverage of `_strategy_type_name`.
  - `OptionValue`'s constructor dispatched on `Val(source::Symbol)` across 4
    helper methods defined inside the struct body — a pattern JET's
    signature-based analysis cannot resolve (a false positive), and which
    also turned out to be genuinely type-unstable whenever `source` is not a
    literal (`@code_warntype` showed `Body::ANY` before the fix). Replaced
    with a single inline validation check in the named inner constructor:
    same behavior, same error message, no JET blind spot, and now infers to
    `OptionValue{T}`.
- **New `docs/src/guide/performance.md` guide** ("Developer Tools" nav
  group). Documents the hot-path-vs-setup-path principle the investigation
  surfaced: code called every solve step (field/Hamiltonian/law/constraint
  evaluation, interpolation, option reads) must stay type-stable; code
  called once per problem (registry/strategy construction) may be dynamic
  by design. Includes 4 `JET.@report_opt` checks that execute live at
  documentation build time, so a hot-path regression breaks the docs build
  rather than just going stale.
- **`Test.@inferred` regression tests** added on every hot-path entry point
  verified stable during the investigation: `VectorField`/`Hamiltonian`/
  `ControlLaw`/`PathConstraint` calls, `Traits.time_dependence`/`feedback`
  accessors, `Differentiation.ad_backend`, `Core.matrix2vec`. Also
  re-enables a previously-commented-out `Strategies.get_parameter_type`
  stability test, confirmed to infer cleanly.
- **New `test/suite/meta/test_performance.jl`**: deterministic allocation
  guards via `BenchmarkTools.@ballocated` (added as a test-only
  dependency), complementing the type-stability tests above — a change can
  stay type-stable yet start allocating, which `@inferred` alone would not
  catch. Two invariant classes, both machine-independent: zero-overhead
  wrappers (`VectorField`/`Hamiltonian`/`ControlLaw`/`PathConstraint` call
  allocations equal the raw wrapped function's) and zero-allocation reads
  (interpolant evaluation, trait accessors, strategy-option reads).
- Setup-path dynamism (`Strategies`/`Options` construction — registry
  building, option validation) is confirmed dispatch-heavy by design and
  left as-is: it runs once per problem, before any solver call, never
  inside a solve loop.

### 📚 Documentation

- **`Plotting`**: added docstrings for the previously-undocumented private
  show helpers `_SHOW_LIMIT`, `_show_axes`, `_show_node` — no functional
  change.

### 🧪 Testing

- Full suite green: **4731/4731**.

## [0.27.6-beta] - 2026-07-12

### 🐛 Bug Fixes

#### **Data** — 6 structs now correctly bound their trait parameters

- **`Hamiltonian`, `PseudoHamiltonian`, `ControlLaw`, `PathConstraint`,
  `Multiplier`, and `ControlledVectorField` now restate `TD<:TimeDependence`,
  `VD<:VariableDependence` (and `FB<:AbstractFeedback` / `K<:AbstractConstraintKind`
  where relevant) directly on their own type-parameter list**, matching what
  their abstract parent (`AbstractHamiltonian{TD,VD}`, etc.) already required.
  `VectorField` and `HamiltonianVectorField` already had the correct pattern
  and were used as the reference.
- **Why**: `<:` between parametric types is a structural comparison of
  *declared* bounds — Julia does not propagate an abstract parent's bound down
  to a concrete subtype's own type-parameter list. Before this fix,
  `Hamiltonian <: AbstractHamiltonian` was formally `false` (verified), even
  though constructing an instance with an invalid `TD`/`VD` already correctly
  threw a `TypeError` at the supertype-check step. This is invisible through
  `isa` on concrete instances, but breaks Julia's method-specificity ranking
  the moment a competing method exists elsewhere in the type hierarchy —
  silently mis-dispatching, or throwing `MethodError: ... is ambiguous`, in
  code that dispatches on these types.
- Also restated the same dropped bounds in 32 `where` clauses across
  `Data/helpers.jl`, the `Base.show` methods for all 8 trait-parametrized
  `Data` types, and `Interpolation.Interpolant`, and added
  `test/suite/meta/test_data_subtyping.jl` as a standing regression guard
  (`Struct <: AbstractParent` for all 10 affected types).
- **No breaking changes to CTBase's own behavior**: every value that could be
  constructed before still builds identically; this only tightens type
  relations that were supposed to hold already. See
  [BREAKING.md](BREAKING.md) for a note on downstream impact.
- Full audit and reasoning: `.reports/2026-07-12_alias-where-bounds-audit.md`
  (companion to CTFlows.jl's `.reports/2026-07-11_alias-where-bounds-audit.md`
  and the Handbook rule in `philosophy/types-traits-interfaces.md`).

## [0.27.5-beta] - 2026-07-11

### 💥 Breaking Changes

#### **Interpolation** — `LinearInterpolant` / `ConstantInterpolant` aliases removed

- **Removed the `LinearInterpolant` and `ConstantInterpolant` type aliases** from
  `CTBase.Interpolation`. Use the parameterised form `Interpolant{Linear}` and
  `Interpolant{Constant}` instead. The aliases are no longer exported.
- **Why**: the aliases were redundant with the parameterised `Interpolant{M}` type and
  added clutter to the public API. The parameterised form is already used everywhere
  internally.
- **Migration**: replace `LinearInterpolant` → `Interpolant{Linear}` and
  `ConstantInterpolant` → `Interpolant{Constant}`. See [BREAKING.md](BREAKING.md).

## [0.27.4-beta] - 2026-07-10

### 🐛 Bug Fixes

#### **Core** — `to_out_of_place` produces AD-friendly functors

- **`Core.to_out_of_place` now widens the output buffer element type from the call
  arguments** instead of always allocating a `Float64` buffer. The buffer type is
  `promote_type(T, <arguments' element types>)`, so the resulting out-of-place function is
  differentiable (its buffer can hold `ForwardDiff.Dual` numbers). The `T` keyword still
  acts as a floor (default `Float64`), so plain numeric calls — including `Int` arguments —
  keep their previous behaviour.
- **Why**: functors produced by `to_out_of_place` (e.g. constraint-by-label functors in
  CTModels) previously threw `MethodError: Float64(::Dual)` when differentiated through
  (e.g. a path constraint in a constrained CTFlows `:total` flow).
- **No breaking changes**: purely additive widening; existing behaviour on `Float64`/`Int`
  arguments is unchanged. See [BREAKING.md](BREAKING.md).

#### **Housekeeping**

- Renamed `CHANGELOGS.md` → `CHANGELOG.md` and `BREAKINGS.md` → `BREAKING.md` to match the
  singular naming used across the control-toolbox ecosystem (CTModels, CTFlows, CTSolvers).

## [0.27.3-beta] - 2026-07-09

### ✨ New Features

#### **Traits** — constraint-kind trait family

- **New `AbstractConstraintKind` trait family**: distinguishes path constraints by which
  primal variables they depend on. Three concrete traits: `StateConstraintKind` (state only),
  `ControlConstraintKind` (control only), `MixedConstraintKind` (state and control).
  Type-parameter-only contract (like `AbstractFeedback`). Added `constraint_kind()` accessor
  and predicates `is_state_constraint()`, `is_control_constraint()`, `is_mixed_constraint()`.

#### **Data** — path constraint and multiplier carriers

- **New `AbstractPathConstraint{K,TD,VD}` and `PathConstraint{F,K,TD,VD}` types**: generic
  carriers for path-constraint functions with constraint-kind, time-dependence, and
  variable-dependence traits. Supports natural call signatures per kind (e.g. `g(x)` for
  state, `g(u)` for control, `g(x,u)` for mixed) and uniform signature `g(t,x,u,v)`.
  User-facing constructors: `StateConstraint(g)`, `ControlConstraint(g)`, `MixedConstraint(g)`.
- **New `AbstractMultiplier{TD,VD}` and `Multiplier{F,TD,VD}` types**: carriers for
  Lagrange multiplier functions with time and variable dependence. Call signature `μ(t,x,p,v)`
  (uniform) or natural forms `μ(x,p)`, `μ(t,x,p)`, etc. Semantically parallel to `Hamiltonian`.
- **Display helpers**: `_kind_label`, `_natural_sig_pc` / `_natural_args_pc` / `_uniform_sig_pc`,
  `_natural_sig_mult` / `_uniform_sig_mult` for `show` support.

### 🔧 Compatibility

- No breaking changes. New types and traits expand the API surface for path constraints
  without affecting existing code.

## [0.27.2-beta] - 2026-07-09

### 🐛 Fixed

- **`CTBasePlots`: user subplot/plot attributes now reach the cells.** `render` /
  `render!` split user `kwargs` into series attributes (`color`, `linewidth`, `label`,
  … — applied to every series) and the rest (`legend`, `grid`, `framestyle`, … —
  applied to every cell). Previously only series attributes were kept, so `legend`,
  `grid` and similar were silently dropped. A user `legend` (and `ylims`) now overrides
  the IR default, so e.g. `plot(sol; label="sol", legend=:bottomright)` shows the label
  on a `:split` figure (whose legend is off by default).

## [0.27.1-beta] - 2026-07-09

### 🔧 Changed

- **`Plotting`: geometry-aware `:auto` weights.** `Stacked` / `Paired` now resolve
  `weights=:auto` from the child's extent along the combinator axis — number of **rows**
  for `Stacked`, number of **columns** for `Paired` (`grid_shape(child)[dim]`) — instead
  of its leaf count. This is unchanged for flat columns (rows == leaf count) but keeps
  cell heights uniform when a paired block is nested inside a stack, e.g.
  `Stacked(Paired(state, costate), control, …)` now gets row weights `n : l : …` rather
  than `2n : l : …`. Needed by the CTModels case layer (Phase 3); CTFlows is unaffected.

## [0.27.0-beta] - 2026-07-09

### ✨ New Features

#### **Plotting** — generic, domain-free plotting engine

- **New `CTBase.Plotting` module**: a backend-agnostic plotting engine shared across the
  Control Toolbox (used by CTFlows and, later, CTModels). It manipulates an intermediate
  representation (IR) — a weighted tree of titled axes carrying time series and
  decorations — and knows nothing about states, controls, costates or optimal control.
  - **IR (pure data)**: `Series`, `HLine`/`VLine`, `Axes`, and a weighted layout tree
    `Leaf`/`HBox`/`VBox`, wrapped in a `Figure`. Deterministic leaf traversal (`leaves`).
  - **Case-layer building blocks**: `Panel` (a titled group of components carrying its own
    time grid and optional per-component style), the level-2 combinators `Stacked` /
    `Paired` / `Grid`, and the `lower` step turning panels into the IR.
  - **Backend contract**: `AbstractPlottingBackend` / `PlotsBackend` with `render` /
    `render!`. The types live in `src`; a missing backend errors with a structured
    `ExtensionError`.
  - **Neutral style vocabulary** (`color`, `linewidth`, `linestyle`, `alpha`, `seriestype`,
    `z_order`) plus a `backend_kwargs` escape hatch, so the IR stays portable.
- **New `CTBasePlots` weak-dependency extension** (loaded with `Plots`): the Plots.jl
  renderer — weighted layout, per-series style with attribute filtering, decorations,
  size heuristics and margins/fonts.

### 🧪 Testing

- Added `test/suite/plotting/`: `test_ir`, `test_combinators`, `test_lowering`,
  `test_heuristics` (backend-free) and `test_contract` (Plots backend). 98 tests.

## [0.26.3-beta] - 2026-07-05

### ✨ New Features

#### **ControlledVectorField**

- **New `ControlledVectorField` data type** in `CTBase.Data` for controlled vector fields with an explicit control argument:
  - **Definition**: `fc(t, x, u[, v])` returns the state derivative — the state-space analogue of `PseudoHamiltonian`
  - **Abstract supertype**: `AbstractControlledVectorField{TD, VD}` with time-dependence and variable-dependence traits
  - **Always out-of-place**: no mutability trait (unlike `AbstractVectorField`); `dynamics_trait = StateDynamics`
  - **Natural + uniform call signatures**: one natural arity per `(TD, VD)` combination and uniform `(t, x, u, v)`
  - **Trait accessors**: `time_dependence`, `variable_dependence`, `dynamics_trait`

#### **ComposedVectorField**

- **New `ComposedVectorField` data type** in `CTBase.Data` for vector fields obtained by composing a `ControlledVectorField` with an `OpenLoop` or `ClosedLoop` control law:
  - **Definition**: `g(t, x, v) = fc(t, x, u(...), v)` — the control is eliminated by the feedback law; state-space analogue of `ComposedHamiltonian`
  - **Subtypes `AbstractVectorField` with `OutOfPlace`**: can be used anywhere a vector field is expected
  - **Trait joins**: composed time/variable dependences are the join of the two inputs (`NonAutonomous`/`NonFixed` win), computed at construction time
  - **Functor**: natural call signatures (one per `(TD, VD)` combination) and uniform `(t, x, v)` call signature
  - **Getters**: `controlled_vector_field(g)` returns the underlying `ControlledVectorField`, `control_law(g)` returns the law
  - **Constructor rejects `DynClosedLoop` laws**: that is the Hamiltonian path (`ComposedHamiltonian`)

### 🧪 Testing

- Added `test/suite/data/test_controlled_vector_field.jl`: construction, traits, all call arities, vector state/control, `Base.show`, type stability (`@inferred`)
- Added `test/suite/data/test_composed_vector_field.jl`: composition values (OpenLoop/ClosedLoop), getters, `Base.show`, cross-trait joins, contract (`AbstractVectorField`/`OutOfPlace`/`StateDynamics`), type stability (`@inferred`), `DynClosedLoop` rejection
- Full suite green: **4315/4315**

## [0.26.2-beta] - 2026-07-05

### ✨ New Features

#### **ComposedHamiltonian**

- **New `ComposedHamiltonian` data type** in `CTBase.Data` for Hamiltonians obtained by composing a `PseudoHamiltonian` with a `DynClosedLoop` control law:
  - **Definition**: `H(t, x, p, v) = H̃(t, x, p, u(t, x, p, v), v)` — the control is eliminated by the feedback law
  - **Subtypes `AbstractHamiltonian`**: can be used anywhere a Hamiltonian is expected; all trait accessors inherited
  - **Trait joins**: composed time/variable dependences are the join of the two inputs (`NonAutonomous`/`NonFixed` win), computed at construction time
  - **Functor**: natural call signatures (one per `(TD, VD)` combination) and uniform `(t, x, p, v)` call signature
  - **Getters**: `pseudo_hamiltonian(H)` returns the underlying `PseudoHamiltonian`, `control_law(H)` returns the `DynClosedLoop` law
  - **Constructor rejects non-`DynClosedLoop` laws**: `OpenLoop` and `ClosedLoop` raise `MethodError`

#### **pseudo_variable_gradient**

- **New AD contract method** in `CTBase.Differentiation` for the pseudo-Hamiltonian variable gradient:
  - `pseudo_variable_gradient(backend, h̃, t, x, p, u, v) → ∂H̃/∂v`: partial derivative with control `u` held **constant**
  - **Partial vs. total**: differs from the total derivative `∂/∂v[H̃(t, x, p, u(t,x,p,v), v)]` whenever the feedback is not stationary (`∂H̃/∂u ≠ 0`)
  - **Extension implementation**: `CTBaseDifferentiationInterface` extension provides concrete implementation using `DifferentiationInterface.jl`
  - **Fallback**: `NotImplemented` on `AbstractADBackend` without the extension

### 🧪 Testing

- Added tests for `ComposedHamiltonian` (composition value, natural/uniform calls, trait joins, getters, `Base.show`, type stability, constructor rejection of non-`DynClosedLoop` laws)
- Added tests for `pseudo_variable_gradient` (`NotImplemented` stub, correctness via DI, control held constant, export check)

### ✅ Compatibility

- **No breaking changes**: purely additive. Existing code unaffected. See [BREAKING.md](BREAKING.md).

## [0.26.1-beta] - 2026-07-04

### ✨ New Features

#### **Feedback Trait Family**

- **New `AbstractFeedback` trait family** in `CTBase.Traits` for encoding how a control law closes the loop:
  - **Tags**: `OpenLoopFeedback` (time/variable only), `ClosedLoopFeedback` (time + state), `DynClosedLoopFeedback` (time + state + costate)
  - **Type-parameter-only contract**: the trait value is read from a type parameter of the concrete data type by the `feedback` accessor; no `has_feedback_trait` guard
  - **Derived predicates**: `is_open_loop(obj)`, `is_closed_loop(obj)`, `is_dyn_closed_loop(obj)` dispatch on the feedback type parameter
  - **Dynamics trait mapping**: open-loop and closed-loop → `StateDynamics`; dynamic closed-loop → `HamiltonianDynamics`

#### **PseudoHamiltonian**

- **New `PseudoHamiltonian` data type** in `CTBase.Data` for scalar functions `H̃(t, x, p, u[, v]) → ℝ` that extend the standard Hamiltonian with an explicit control argument `u`:
  - **Abstract supertype**: `AbstractPseudoHamiltonian{TD,VD}` with trait accessors
  - **Concrete struct**: `PseudoHamiltonian{F,TD,VD}` with keyword constructor `PseudoHamiltonian(f; is_autonomous, is_variable)`
  - **Natural and uniform call signatures** matching the time/variable dependence traits
  - **Dynamics trait**: always `HamiltonianDynamics`

#### **ControlLaw**

- **New `ControlLaw` data type** in `CTBase.Data` for control law functions `u(⋯) → 𝒰`:
  - **Abstract supertype**: `AbstractControlLaw{FB,TD,VD}` with feedback, time, and variable dependence trait accessors
  - **Concrete struct**: `ControlLaw{F,FB,TD,VD}` with typed constructor
  - **User-facing constructors**: `OpenLoop(f; ...)`, `ClosedLoop(f; ...)`, `DynClosedLoop(f; ...)` fixing the feedback trait
  - **Feedback-dependent call signatures**: natural and uniform signatures vary by feedback trait
  - **Dynamics trait**: determined by feedback (open/closed-loop → `StateDynamics`; dynamic closed-loop → `HamiltonianDynamics`)

#### **Pseudo-Hamiltonian Gradient Methods**

- **New AD contract methods** in `CTBase.Differentiation` for pseudo-Hamiltonian gradients:
  - `pseudo_hamiltonian_gradient(backend, h̃, t, x, p, u, v) → (∂H̃/∂x, ∂H̃/∂p)`: non-negated partial derivatives
  - `pseudo_hamiltonian_control_gradient(backend, h̃, t, x, p, u, v) → ∂H̃/∂u`: control gradient (vanishes along optimal trajectories by PMP stationarity)
  - **Rationale**: splitting `∂H̃/∂u` from `(∂H̃/∂x, ∂H̃/∂p)` reflects the distinct role of the stationarity condition and avoids computing the control gradient when only the state/costate gradients are needed
  - **Extension implementation**: `CTBaseDifferentiationInterface` extension provides concrete implementations using `DifferentiationInterface.jl`
  - **Fallback**: `NotImplemented` on `AbstractADBackend` without the extension

### 📚 Documentation

- **Guide pages updated**:
  - `traits.md`: added Feedback trait family section with type-parameter-only contract note, predicates, and dynamics trait mapping; added Feedback to Other families table and accessor/predicate summary
  - `data.md`: added PseudoHamiltonian section (construction, calling, dynamics trait) and ControlLaw section (constructors, call signatures, feedback→dynamics mapping); updated overview table, typed constructors, and See also
  - `differentiation.md`: updated contract count to nine methods; added Pseudo-Hamiltonian gradients section with examples; updated extension note and See also
- **Docstring compliance**: aligned all docstrings in `feedback.jl`, `abstract_control_law.jl`, `control_law.jl`, `abstract_pseudo_hamiltonian.jl`, `pseudo_hamiltonian.jl`, `abstract_ad_backend.jl`, and `CTBaseDifferentiationInterface.jl` with the Handbook conventions (`See also:` inline lines, `# Returns`/`# Arguments` sections, `# Output` for show methods)
- **API reference**: added `feedback.jl`, `abstract_control_law.jl`, `control_law.jl`, `abstract_pseudo_hamiltonian.jl`, `pseudo_hamiltonian.jl` to auto-generated API pages

### 🧪 Testing

- Added tests for `pseudo_hamiltonian_gradient` (return signature `(grad_x, grad_p)`) and `pseudo_hamiltonian_control_gradient` (return `grad_u`), including `NotImplemented` error tests and `DifferentiationInterface` extension tests
- Added `pseudo_hamiltonian_control_gradient` to export-list checks in `test_differentiation_module.jl`

### ✅ Compatibility

- **No breaking changes**: purely additive. Existing code unaffected. See [BREAKING.md](BREAKING.md).

## [0.26.0-beta] - 2026-06-28

### ✨ New Features

#### **Control Dependence Trait**

- **New `ControlDependence` trait family** in `CTBase.Traits` for encoding control presence in optimal control problems at the type level:
  - **Tags**: `ControlFree` (no control input, `ẋ = f(t, x, v)`) and `WithControl` (control input, `ẋ = f(t, x, u, v)`)
  - **Opt-in contract**: types implement `has_control_dependence_trait` and `control_dependence` to enable trait support
  - **Derived predicates**: `is_control_free(obj)` and `has_control(obj)` follow generically
  - **Concrete singleton tags**: consistent with `Fixed`/`NonFixed`, suitable for reading from a field type
- **Purpose**: enables Holy-trait dispatch in downstream packages (CTModels declares the trait on `Model`; CTFlows dispatches `Flow(ocp)` on control presence to route control-free vs with-control problems)

### 🔄 Refactoring

- **Strict-contract machinery**: factored the fallback exception bodies shared by the strict opt-in families (time-dependence, variable-dependence, mutability, control-dependence) into two internal helpers `_throw_missing_trait` and `_throw_trait_not_implemented`, eliminating ~70% duplication. Error messages and behaviour are byte-identical.
- **`_caller_function_name`**: generalised the stacktrace filter to match any `has_<family>_trait` predicate via a `startswith`/`endswith` pattern instead of a hard-coded name list (auto-handles future families).
- **`has_variable`**: collapsed the duplicate body to a direct alias `has_variable(obj) = is_variable(obj)`.

### 📚 Documentation

- **Traits guide**: documented the two trait contract templates (strict opt-in vs default-valued capability) with the selection criterion; added a *Control dependence* section and a note on abstract-vs-concrete trait types.
- **Module docstring**: `CTBase.Traits` now describes both contract templates.
- **API reference**: added `control_dependence.jl` to the auto-generated Traits API page.

### 🧪 Testing

- Added `test/suite/traits/test_control_dependence.jl` (25 tests) mirroring the variable-dependence test structure; updated export-list checks in `test_traits_module.jl`. Traits suite: **301/301** passing.

### ✅ Compatibility

- **No breaking changes**: purely additive. Existing predicates and trait families are unchanged. See [BREAKING.md](BREAKING.md).

## [0.25.0-beta] - 2026-06-26

### ⚠️ Breaking Changes

- **NotProvided moved to Core (no re-export)**: `NotProvidedType` and `NotProvided` are now
  defined and exported **only** from `CTBase.Core`. They are **no longer available** from
  `CTBase.Options` — `CTBase.Options.NotProvided` / `CTBase.Options.NotProvidedType` no longer
  exist. Replace any `Options.NotProvided` usage with `Core.NotProvided` (or
  `CTBase.Core.NotProvided`).
- `CTBase.Core.NotProvided` is the canonical ecosystem-wide "not provided" sentinel.

### 🔄 Refactoring

- `CTBase.Options` now only defines the extraction-internal `NotStored` / `NotStoredType`
  sentinels (file renamed `not_provided.jl` → `not_stored.jl`). Internal Options/Strategies
  code references `Core.NotProvidedType` directly.

## [0.24.0-beta] - 2026-06-25

### ✨ New Features

#### **Differentiation Module**

- **Automatic differentiation backend strategies**: Added comprehensive AD backend infrastructure for computing gradients
  - **AbstractADBackend**: Abstract contract for AD backends with trait-based dispatch
  - **DifferentiationInterface strategy**: Concrete strategy wrapping DifferentiationInterface.jl backends (e.g., `AutoForwardDiff()`)
  - **Hamiltonian gradient computation**: `hamiltonian_gradient(backend, h, t, x, p, v)` → (∂H/∂x, ∂H/∂p)
  - **Variable gradient computation**: `variable_gradient(backend, h, t, x, p, v)` → ∂H/∂v
  - **Generic differentiation methods**: `gradient`, `derivative`, `differentiate`, `pushforward` for flexible AD operations
  - **ADTypes integration**: Hard dependency on ADTypes.jl with `AutoForwardDiff` as default backend
  - **DifferentiationInterface extension**: CTBaseDifferentiationInterface extension for gradient computation
  - **Construction defaults**: `__ad_backend` for trait-based backend selection
- **Full test coverage**: Added comprehensive test suite for Differentiation module
- **Documentation**: Added `docs/src/guide/differentiation.md` with complete Differentiation module guide
- **Migration from CTFlows**: AD backend strategies moved from CTFlows to CTBase.Differentiation for ecosystem-wide sharing
- **Self-contained module**: CTBase.Differentiation depends on CTBase.Data, CTBase.Strategies, CTBase.Exceptions, and ADTypes
- **No breaking changes**: Purely additive feature with backward-compatible API. No migration required.

### 🔄 Dependencies

- **ADTypes.jl**: Added as hard dependency for AD backend type definitions
- **DifferentiationInterface.jl**: Added as weak dependency with extension support

### 🏗️ Architecture

- **Shared AD infrastructure**: Moved AD backend strategies from CTFlows to CTBase.Differentiation
  - Enables automatic differentiation across control-toolbox packages without duplication
  - Provides abstract contract for AD backends with trait-based dispatch
  - Supports multiple AD backends through strategy pattern
  - Integrates with CTBase.Strategies for solver configuration

### 🧹 Maintenance

- **Documentation refinement**: Refined Differentiation docstrings and guide synchronization
- **Test coverage**: Added gradient/derivative tests for DifferentiationInterface extension
- **Version bump**: Bumped to 0.24.0-beta for Differentiation module addition.

## [0.23.0-beta] - 2026-06-25

### ✨ New Features

#### **Data Module**

- **Vector fields and Hamiltonian structures**: Added comprehensive data structures for vector fields and Hamiltonian systems
  - **VectorField**: Encapsulates vector-field functions with time-dependence and variable-dependence traits
  - **AbstractVectorField**: Abstract base type for vector fields
  - **Hamiltonian**: Hamiltonian function representation with traits
  - **AbstractHamiltonian**: Abstract base type for Hamiltonians
  - **HamiltonianVectorField**: Hamiltonian vector field combining Hamiltonian and vector field concepts
  - **AbstractHamiltonianVectorField**: Abstract base type for Hamiltonian vector fields
  - **Construction defaults**: `__is_autonomous`, `__is_variable`, `__is_inplace` for trait-based construction
  - **Helper functions**: Utilities for working with vector fields and Hamiltonians
- **Full test coverage**: Added comprehensive test suite for Data module
- **Documentation**: Added `docs/src/guide/data.md` with complete Data module guide
- **Migration from CTFlows**: Vector fields and Hamiltonian structures moved from CTFlows to CTBase.Data for ecosystem-wide sharing
- **Self-contained module**: CTBase.Data depends only on CTBase.Traits and CTBase.Exceptions
- **No breaking changes**: Purely additive feature with backward-compatible API. No migration required.

### 🏗️ Architecture

- **Shared data infrastructure**: Moved vector fields and Hamiltonian structures from CTFlows to CTBase.Data
  - Enables vector field and Hamiltonian representation across control-toolbox packages without duplication
  - Provides common abstractions for dynamical systems with trait-based dispatch
  - Supports type-safe handling of time-dependence and variable-dependence traits

### 🧹 Maintenance

- **Documentation improvements**: Reordered Core Concepts sidebar by conceptual layers
- **Test runner improvements**: Renamed TestOptions to TestData for clarity
- **Version bump**: Bumped to 0.23.0-beta for Data module addition.

## [0.22.0-beta] - 2026-06-23

### ✨ New Features

#### **Traits Module**

- **Comprehensive trait system**: Added full trait infrastructure for type-level dispatch across control-toolbox ecosystem
  - **Time dependence traits**: `TimeDependence`, `Autonomous`, `NonAutonomous` for distinguishing autonomous vs non-autonomous systems
  - **Variable dependence traits**: `VariableDependence`, `Fixed`, `NonFixed` for systems with/without variable parameters
  - **Mutability traits**: `AbstractMutabilityTrait`, `InPlace`, `OutOfPlace` for in-place vs out-of-place evaluation
  - **Mode traits**: `AbstractModeTrait`, `EndPointMode`, `TrajectoryMode` for point-to-point vs trajectory integration
  - **Dynamics traits**: `AbstractDynamicsTrait`, `StateDynamics`, `HamiltonianDynamics`, `AugmentedHamiltonianDynamics` for dynamics type specification
  - **AD traits**: `AbstractADTrait`, `WithAD`, `WithoutAD` for automatic differentiation capability
  - **Variable costate traits**: `AbstractVariableCostateCapability`, `SupportsVariableCostate`, `NoVariableCostate` for costate variable support
  - **Abstract trait base**: `AbstractTrait` as root of trait hierarchy
  - **Helper functions**: Boolean predicates (`is_autonomous`, `is_variable`, `is_inplace`, etc.) and trait query functions
- **Full test coverage**: Added comprehensive test suites for all trait modules (1138+ tests total)
- **Documentation**: Added `docs/src/guide/traits.md` with complete trait system guide
- **Migration from CTFlows**: Traits moved from CTFlows to CTBase for ecosystem-wide sharing
- **No breaking changes**: Purely additive feature with backward-compatible API. No migration required.

### 🏗️ Architecture

- **Shared trait infrastructure**: Moved trait types from CTFlows to CTBase.Traits
  - Enables trait-based dispatch across control-toolbox packages without duplication
  - Provides type-level abstractions for system properties (time dependence, mutability, dynamics, etc.)
  - Supports compile-time optimizations through trait-based dispatch

### 🧹 Maintenance

- **Docstring compliance**: Fixed all docstring cross-references in Traits and Strategies modules
  - Added full module paths to all internal `@ref` references
  - Changed `@extref` to `@ref` for internal symbols
  - Removed CTFlows references from trait docstrings
- **Version bump**: Bumped to 0.22.0-beta for Traits module addition.

## [0.21.1-beta] - 2026-06-23

### 🔄 Breaking Changes

#### **Module Rename: Extensions → DevTools**

- **Renamed submodule**: `CTBase.Extensions` → `CTBase.DevTools` to better reflect its purpose (internal developer tools, not a general extension system)
- **Unchanged API**: All tag types and functions remain unchanged:
  - `run_tests`
  - `postprocess_coverage`
  - `automatic_reference_documentation`
  - `AbstractTestRunnerTag`, `TestRunnerTag`
  - `AbstractDocumenterReferenceTag`, `DocumenterReferenceTag`
  - `AbstractCoveragePostprocessingTag`, `CoveragePostprocessingTag`
- **Migration**: Replace `CTBase.Extensions` with `CTBase.DevTools` and `import CTBase.Extensions` with `import CTBase.DevTools` at all call sites

### ✨ New Features

#### **Core Utilities**

- **AbstractCache**: Added abstract base type for computation caches in `Core/caches.jl`
  - Generic type for storing pre-allocated buffers and prepared plans (e.g. AD plans)
  - Concrete cache subtypes defined by packages/extensions providing specific backends
  - Exported from `CTBase.Core` for reuse across control-toolbox ecosystem
- **make_coerce**: Added shape-matching coercion helper in `Core/function_utils.jl`
  - Returns `only` for scalars to extract single element from 1-element vectors
  - Returns `identity` for arrays (`AbstractVector`, `AbstractMatrix`) as no-op
  - Used to map uniform vector-valued results back to natural input shape
  - Exported from `CTBase.Core` for reuse across control-toolbox ecosystem

### 🏗️ Architecture

- **Shared infrastructure**: Moved generic, dependency-free building blocks from CTFlows to CTBase.Core
  - Enables sharing across control-toolbox packages without duplication
  - `AbstractCache` provides common interface for computation caches
  - `make_coerce` provides uniform shape coercion strategy

### 🧹 Maintenance

- **Version bump**: Bumped to 0.21.1-beta for module rename and core utilities.

## [0.21.0-beta] - 2026-06-22

### ✨ New Features

#### **Configurable Color Palette System**

- **Flexible color management**: Added `Style` and `Palette` types for ANSI color management in `Core/palette.jl`
- **Built-in palettes**: Three pre-configured palettes for different use cases
  - `DEFAULT`: Standard colors for general use
  - `MONOCHROME`: Grayscale palette for monochrome terminals
  - `HIGH_CONTRAST`: Accessibility-focused palette with high contrast colors
- **Runtime switching**: `set_palette!(palette)` to switch palettes at runtime, `reset_palette!()` to restore defaults
- **Fine-grained customization**: `set_color!(role, color)` to customize specific semantic roles (success, error, warning, info, etc.)
- **Visual preview**: `show_palette()` displays current palette configuration with color samples
- **Integration**: Updated all display paths (Core, Exceptions, TestRunner) to use active palette
- **Documentation**: Comprehensive guide in `docs/src/guide/color-system.md`

#### **CTSolvers Infrastructure**

- **Strategies module**: Moved CTSolvers core infrastructure to CTBase
  - Options system for solver configuration
  - Orchestration layer for solver selection
  - Strategy abstractions for extensible solver implementations
- **Foundational infrastructure**: Provides shared infrastructure for solver selection and configuration across control-toolbox packages

### 📚 Documentation

#### **Documentation Structure Refactor**

- **Handbook migration**: Moved `dev/` directory to control-toolbox/Handbook repository
  - Philosophy, rules, and planning templates now maintained in centralized Handbook
- **Agent guides**: Rewrote `AGENTS.md` and `CLAUDE.md` to redirect Developer Resources to Handbook
- **Directory READMEs**: Added `README.md` in `src/`, `ext/`, `test/`, `docs/` with package-specific context
  - All READMEs point to control-toolbox Handbook for conventions
- **README update**: Updated main README with latest ABOUT.md, INSTALL.md, CONTRIBUTING.md and badges

### 🧪 Testing

- **Color palette tests**: Added comprehensive test suite in `test/suite/core/test_palette.jl` (259 tests)
  - Palette construction and validation
  - Color role mapping and customization
  - Runtime palette switching
  - Visual preview generation
  - Integration with display paths
- **TestRunner progress tests**: Updated progress display tests for palette integration (25 new assertions)
- **Core display tests**: Updated existing display tests for palette system (27 assertions modified)

### 🧹 Maintenance

- **Typos configuration**: Added `_typos.toml` for spell checking across the codebase
- **Version bump**: Bumped to 0.21.0-beta for feature release.

## [0.20.0-beta] - 2026-06-15

### 🐛 Bug Fixes

- **ANSI color detection**: Fixed `get_format_codes` bug where color detection was disabled (`supports_color = true` → `get(io, :color, false)`)

### ♻️ Refactoring

- **ANSI display unification**: Centralized all ANSI formatting utilities in `Core/display.jl` to provide a single source of truth
  - Added `_apply_ansi(s, code, io::IO)` base function with color detection
  - Added semantic wrappers: `_dim`, `_bold`, `_red`, `_yellow`, `_green`
  - All ANSI functions remain private (underscore prefix, not exported)
- **AbstractTag organization**: Moved `AbstractTag` from `Core/display.jl` to dedicated `Core/tags.jl` for better module organization
- **Module load order**: Changed `CTBase.jl` to load Core before Exceptions (was stale comment "must load first")
- **Qualified imports**: `Exceptions/display.jl` now uses qualified calls (`Core._dim`, `Core._bold`, etc.) instead of local definitions

### 🧪 Testing

- **Core display tests**: Added `test_core_display.jl` with comprehensive tests for ANSI functions (52 assertions)
  - Tests color detection (with/without color)
  - Tests all ANSI wrappers
  - Tests `get_format_codes` NamedTuple structure

## [0.19.0-beta] - 2026-06-11

### ✨ New Features

#### **Interpolation Module**

- **New module**: Added `Interpolation` module with interpolation utilities migrated from CTModels.Utils (issue #445)
- **Linear interpolation**: `ctinterpolate(x, f)` creates a linear interpolant with flat extrapolation beyond bounds
- **Constant interpolation**: `ctinterpolate_constant(x, f)` creates a right-continuous piecewise-constant (steppost) interpolant
- **Typed interpolants**: `Interpolant{Linear}` and `Interpolant{Constant}` parametric types with type-stable call methods
- **Custom display**: Added `show` methods for interpolants showing method type and node count
- **Optimal control support**: Constant interpolation implements standard steppost behavior for control applications

#### **Core Utilities**

- **Matrix utilities**: Extended `Core` module with `matrix2vec` for matrix-to-vector conversion (public)
- **Function utilities**: Added `to_out_of_place` for out-of-place function transformation (private)
- **Validation macro**: Added `@ensure` macro for argument validation (private)

### 📚 Documentation

- **API reference**: Updated `docs/api_reference.jl` to include new Interpolation module with public and private documentation
- **Core documentation**: Extended Core API reference to include matrix_utils, function_utils, and macros
- **Docstrings**: Comprehensive docstrings with `$(TYPEDSIGNATURES)` and julia-repl examples

### 🧪 Testing

- **Interpolation tests**: 56 tests covering linear/constant interpolation, extrapolation, non-uniform grids, vector values, type stability, and display
- **Function utils tests**: 18 tests for `to_out_of_place` function transformation
- **Macro tests**: 14 tests for `@ensure` validation macro
- **Matrix utils tests**: 26 tests for `matrix2vec` and related utilities
- **All tests pass**: 1237/1237 tests pass (45.9s)

### 🏗️ Architecture

- **Modular design**: Split utilities by responsibility (Interpolation module + Core extensions) rather than monolithic Utils module
- **Qualified imports**: All new code follows CTBase convention of qualified imports without top-level exports
- **Type stability**: Interpolant call methods are type-stable with `@inferred` tests

### 🧹 Maintenance

- **Version bump**: Bumped to 0.19.0-beta for feature release.

## [0.18.15-beta] - 2026-06-06

### 📚 Documentation

#### **Philosophy Documentation**

- **Added philosophy documentation**: Added comprehensive code philosophy documentation in `dev/philosophy/`
  - `modules.md`: Submodule organization, imports/qualification, DAG, exports
  - `types-traits-interfaces.md`: Types vs traits, interfaces/contracts, SOLID/DRY/YAGNI, type stability
  - `exceptions.md`: The 7 exceptions and the choice rule
  - `docstrings.md`: Docstring templates, cross-references, example safety
  - `testing.md`: Categories, fakes/stubs, module + callable function template
  - `documentation.md`: API generation, guides, draft workflow
- **Added agent guides**: Added `AGENTS.md` (agent navigation guide) and `CLAUDE.md` (Claude project context)
- **Added planning template**: Added `dev/PLAN.md` for implementation plans
- **Added operational rules**: Added `dev/RULES.md` for MCP, doc build, git, and output capture procedures

#### **Documentation Build Improvements**

- **Faster builds**: Changed `docs/make.jl` from `Pkg.activate/instantiate` to `pushfirst!(LOAD_PATH, ...)` for faster builds
- **Fixed cross-references**: Fixed unresolved `@ref` links for extension tags (AbstractCoveragePostprocessingTag, TestRunnerTag, AbstractTestRunnerTag)
- **Added examples**: Added example code blocks for extension tags in docstrings
- **Refactored docstrings**: Rewrote ExtensionError and SolverFailure docstrings with `$(TYPEDEF)`, standardized sections, and cross-references

### 🐛 Bug Fixes

#### **TestRunner Auto-Discovery**

- **Fixed non-recursive discovery**: Fixed test discovery in auto-discovery mode to use `_collect_test_files_recursive` instead of flat `readdir`
- **Impact**: Tests in subdirectories were silently ignored in auto-discovery mode; now properly collected recursively

#### **Typed Exceptions (Tenet 6)**

- **Replaced untyped errors**: Replaced all `error()` and `ArgumentError` with structured CTBase exceptions across `ext/` files
  - `ext/TestRunner.jl`: 7 replacements (IncorrectArgument, PreconditionError)
  - `ext/CoveragePostprocessing.jl`: 4 replacements (PreconditionError)
  - `ext/DocumenterReference.jl`: 2 replacements (IncorrectArgument)
- **Fixed invalid Julia syntax**: Fixed 2 occurrences of `catch e::CTBase.Exceptions.CTException` → `catch e` + `e isa ... || rethrow()`
- **Fixed docstring output**: Corrected incorrect output in `_progress_bar` docstring (width=20 → 10 blocks)
- **Updated tests**: Updated 7 test files to reflect new exception types

### 🧹 Code Quality

#### **Import Qualification**

- **Qualified imports**: Changed `using DocStringExtensions` to `import DocStringExtensions: TYPEDEF, TYPEDSIGNATURES` in all submodules
- **Qualified Coverage import**: Changed `using Coverage` to `using Coverage: Coverage` in CoveragePostprocessing
- **Removed circular import**: Removed `using CTBase` from src/Exceptions/Exceptions.jl
- **Removed redundant imports**: Removed redundant `using DocStringExtensions` from src/Descriptions/types.jl

#### **Code Cleanup**

- **Removed dead ternary branches**: Simplified `_normalize_selections` and `_builder_to_string` in TestRunner
- **Fixed byte-indexing**: Changed path slicing from byte-indexing to `relpath()` in CoveragePostprocessing
- **Fixed collision risk**: Normalized flat names in cov file flattening to prevent collisions

### 🧪 Testing

- **All tests pass**: 1161/1161 tests pass
- **Documentation builds**: Documentation builds successfully with no extension errors

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.15-beta for development.

## [0.18.14-beta] - 2026-05-30

### ✨ New Features

#### **TestRunner Progress Display Refactoring**

- **Parameter rename**: Renamed `progress` to `show_progress_line` for clearer semantics
- **Granular control**: Added `show_progress_bar` parameter to control only the graphical bar `[█░░░...]`
- **Minimal display**: Users can now set `show_progress_line=true, show_progress_bar=false` to display `✓ [01/76] suite/test.jl (0.2s)` without the graphical bar
- **Parameter rename**: Renamed `full_bar_threshold` to `progress_bar_threshold` for consistency with new naming scheme
- **Documentation updated**: TestRunner guide updated with new parameter names and examples
- **Tests updated**: Added tests for `show_progress_bar=false` behavior

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.14-beta for development.

## [0.18.13-beta] - 2026-05-30

### ✨ New Features

#### **TestRunner Cursor-Style Progress Bar**

- **Cursor-style display**: Progress bar now uses cursor-style where only the current test position is filled for successes
- **Persistent error markers**: Failures and skips remain visible at their original positions while successes are ephemeral
- **Lighter visual**: Creates a cleaner, less cluttered display that's easier to scan
- **Compressed mode**: Single cursor block advances without repetition in compressed mode
- **Documentation updated**: TestRunner guide updated with cursor-style examples

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.13-beta for development.

## [0.18.12-beta] - 2026-05-30

### ✨ New Features

#### **TestRunner Progress Bar Customization**

- **Configurable threshold**: Added `full_bar_threshold` parameter to `CTBase.Extensions.run_tests` (default: 50)
- **Flexible display**: Users can now customize the maximum number of tests for full-resolution progress bar
- **Terminal adaptation**: Smaller thresholds for narrow terminals, larger for wide displays
- **Internal propagation**: Parameter propagated to `_make_default_on_test_done`, `_format_progress_line`, and `_bar_width`
- **Documentation updated**: TestRunner guide updated with examples and threshold explanation
- **Test coverage**: Added 14 unit tests for custom threshold behavior

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.12-beta for development.

## [0.18.11-beta] - 2026-05-17

### 🐛 Bug Fixes

#### **Coverage Report Filtering**

- **Fixed file filtering**: Coverage reports now only include files with actual .cov data
- **Removed spurious 0% entries**: Files without coverage data no longer appear in reports
- **Helper function added**: `_get_pid_suffix` extracts PID suffix from .cov file paths for matching
- **Improved accuracy**: Global coverage percentages now reflect only tested files

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.11-beta for development.

## [0.18.10-beta] - 2026-05-17

### 🧹 Maintenance

- **Version bump**: Bumped to 0.18.10-beta for development. No functional changes.

## [0.18.9-beta] - 2026-05-17

### ✨ New Features

#### **Coverage Post-Processing Options**

- **Configurable report limits**: Added `worst_n_files::Int=20` and `max_uncovered_lines::Int=200` keyword arguments to `postprocess_coverage`
- **Backward compatibility**: Default values maintain existing behavior
- **Input validation**: Throws `IncorrectArgument` for invalid values (≤ 0)
- **Configurable constants**: Added `WORST_N_FILES` and `MAX_UNCOVERED_LINES` constants in `test/coverage.jl` for easy customization

### 🧪 Testing

- **Comprehensive test coverage**: Added tests for coverage post-processing options
  - Default behavior tests (verifies 20/200 limits)
  - Custom `worst_n_files` tests (verifies limit enforcement)
  - Custom `max_uncovered_lines` tests (verifies limit enforcement)
  - Invalid option tests (verifies `IncorrectArgument` for 0 and negative values)
- **All tests passing**: 1141 tests pass including 6 new tests for coverage options

### 📦 API Changes

- **Extensions module**: Extended `postprocess_coverage` signature with new keyword arguments
- **CoveragePostprocessing extension**: Updated backend implementation to use configurable limits

## [0.18.8] - 2026-05-04

### ✨ New Features

#### **SolverFailure Exception**

- **New exception type**: Added `SolverFailure` exception for reporting solver/integrator failures across the toolbox
- **Generic retcode support**: Accommodates different solver types (SciML integrators, NLP solvers, linear solvers)
  - SciML: `:Unstable`, `:DtLessThanMin`, `:MaxIters`
  - NLP: `:Infeasible`, `:MaxIterations`, `:Stalled`
  - Linear: condition number indicators, singular matrix flags
- **Enriched context**: Fields for `retcode`, `suggestion`, and `context` to provide actionable error information
- **User-friendly display**: Emoji-based display with 🔧 for return codes
- **Cross-package utility**: Suitable for use across CTFlows, CTDirect, and other control-toolbox packages

#### **Documentation Updates**

- **Exception guide**: Added comprehensive `SolverFailure` section to `docs/src/guide/exceptions.md`
- **Hierarchy update**: Updated exception hierarchy diagram to include `SolverFailure`
- **Quick reference**: Added `SolverFailure` to decision table for exception selection
- **Usage examples**: Provided examples for ODE integration, optimization, and linear solver failures

### 🧪 Testing

- **Comprehensive test coverage**: Added tests for `SolverFailure` in all test suites
  - `test_types.jl`: Hierarchy and construction tests
  - `test_display.jl`: Display tests (minimal, full fields, edge cases)
  - `test_exceptions.jl`: Exception throwing and output tests
- **All tests passing**: 315 tests pass including 15 new tests for `SolverFailure`

### 📦 API Changes

- **Exception module**: Exported `SolverFailure` from `CTBase.Exceptions`
- **Display module**: Added display logic in `format_user_friendly_error` and `Base.showerror`

## [0.18.7] - 2026-03-31

### 🧹 Maintenance

#### **Version Stabilization**

- **Stable release**: Bumped from 0.18.6-beta to 0.18.7 for stable release
- **No functional changes**: Version promotion only, all features from 0.18.6-beta preserved

#### **Code Quality**

- **Code formatting**: Applied JuliaFormatter across the codebase for consistent style
- **Standardized formatting**: Improved readability and maintainability

#### **Infrastructure**

- **CI improvements**: Enhanced CompatHelper workflow with subdirs input
- **Better dependency management**: More robust compatibility checking

## [0.18.6-beta] - 2026-03-17

### 🛠 Enhancements

#### **Documenter Color Compatibility**

- **ANSI escape sequence support**: Added ANSI color formatting for exception display in generated documentation
- **Replaced printstyled calls**: Migrated from `printstyled()` to raw ANSI escape sequences in `src/Exceptions/display.jl`
- **Automatic CSS conversion**: Documenter now automatically converts ANSI sequences to CSS classes for web display
- **Helper functions**: Added `_ansi_color()`, `_ansi_reset()`, and `_print_ansi_styled()` for consistent color formatting
- **Type support**: Extended color formatting to support `String`, `Symbol`, and `Type` inputs

#### **Testing Updates**

- Updated exception display tests to verify ANSI output format
- All tests pass with new ANSI color implementation (106/106)

### 🧹 Maintenance

- Version bump to 0.18.6-beta for feature enhancement

## [0.18.5] - 2026-03-09

### 🧹 Maintenance

#### **Documentation Reference Fixes**

- Fixed cross-reference syntax in docstrings by removing unnecessary `@ref` macros
- Updated references in `src/Exceptions/types.jl` for cleaner documentation links
- Updated references in `src/Descriptions/` module files for consistency
- Updated references in extension files (`ext/TestRunner.jl`, `ext/DocumenterReference.jl`, `ext/CoveragePostprocessing.jl`)
- Improved documentation rendering and link consistency across the codebase

#### **Version Update**

- Bumped version to 0.18.5 for maintenance release

## [0.18.4] - 2026-03-02

### 🧹 Maintenance & Documentation

#### **Test Artifacts Cleanup**

- Removed `test/extras/` directory containing progress bar demos and example scripts
- Removed `test/src/` temporary artifacts from Documenter testing
- Updated `.gitignore` to exclude `test/_test_*/` pattern for temporary test artifacts
- Improved repository hygiene by removing 2286 lines of test artifacts

### 📚 Documentation

#### **TestRunner Internal Documentation**

- Added comprehensive docstrings for internal TestRunner helper functions
- Documented `_FULL_BAR_THRESHOLD` constant and its purpose for progress bar resolution
- Added detailed documentation for severity mapping functions (`_severity`, `_color_for_severity`, `_block_char_for_severity`)
- Documented backward compatibility shim `_default_on_test_done` with usage guidance

## [0.18.3-beta] - 2026-02-19

### 🛠 Enhancements

- **TestRunner**: Full-resolution progress bar up to 50 tests with cumulative coloring (green/yellow/red), brackets reflect max severity; compressed mode retains uniform bar.
- **Progress demo**: Added `test/extras/progress/real_bar.jl` for realistic bar simulation with history (skips/failures).
- **Documentation**: Module docstrings now appear on public API pages only.

### 🧪 Testing

- Updated progress display tests for new 50-width threshold and cumulative bar rendering.

## [0.18.2-beta] - 2026-02-16

### 🧹 Maintenance

- Version bump only; no functional changes recorded.

## [0.18.1-beta] - 2026-02-16

### 🧠 Documentation

- Public API pages now include module docstrings (private pages unaffected).

### 🧹 Maintenance

- Removed `.vscode/` artefacts from version control (gitignore hygiene).

## [0.18.0-beta] - 2025-02-04

### 🚀 Major Features

#### **Modular Architecture Overhaul**

- **Complete reorganization** of the codebase into thematic modules:

```text
src/
├── Core/           # Fundamental types and utilities
├── Exceptions/     # Enhanced error handling system
├── Unicode/        # Unicode character utilities
├── Descriptions/   # Description management
└── Extensions/     # Extension system with tag-based dispatch
```

- **Improved maintainability** through clear separation of concerns
- **Better testability** with isolated module boundaries

#### **Enhanced Exception System**

- **New exception types** with rich context:
  - `PreconditionError`: Replaces `UnauthorizedCall` for state-related errors
  - `ParsingError`: For syntax and structure validation errors
  - `AmbiguousDescription`: Enhanced with diagnostic capabilities
  - `ExtensionError`: Improved with feature and context information
- **Rich error messages** with optional fields for suggestions, context, and diagnostics
- **User-friendly display** with emojis and structured formatting
- **Better debugging experience** with detailed error context

#### **Professional Extension System**

- **Tag-based dispatch** for extension points:
  - `AbstractDocumenterReferenceTag` / `DocumenterReferenceTag`
  - `AbstractCoveragePostprocessingTag` / `CoveragePostprocessingTag`  
  - `AbstractTestRunnerTag` / `TestRunnerTag`
- **Three core extensions**:
  - `DocumenterReference`: API documentation generation
  - `CoveragePostprocessing`: Test coverage analysis and reporting
  - `TestRunner`: Advanced test execution with glob patterns
- **Clean separation** between extension points and implementations

#### **Advanced Test Runner**

- **Glob pattern support** for test selection
- **Configurable filename/function name builders**
- **Dry run mode** for test planning
- **Recursive test discovery** in subdirectories
- **Integration with Julia's test ecosystem**

### 📈 Enhancements

#### **Documentation Improvements**

- **Complete documentation rewrite** with modular tutorials
- **API reference generation** with automatic categorization
- **Enhanced coverage reporting** with visual summaries
- **Professional documentation guides** for developers

#### **Testing Infrastructure**

- **Modular test organization** by functionality (not source structure)
- **Comprehensive test coverage** with quality metrics
- **Automated code quality checks** with Aqua.jl
- **Performance and type stability testing**

#### **Developer Experience**

- **Improved error messages** with actionable suggestions
- **Better Unicode support** for mathematical notation
- **Enhanced description management** with intelligent completion
- **Professional project structure** following Julia best practices

### 🔧 Internal Changes

#### **Code Quality**

- **Strict adherence** to Julia style guidelines
- **Comprehensive type annotations** for better performance
- **Memory allocation optimization** for critical paths
- **Extensive documentation** for all public APIs

#### **Testing Standards**

- **Contract-first testing** methodology
- **Unit and integration test separation**
- **Mock and fake implementations** for isolated testing
- **Deterministic and reproducible tests**

#### **Performance**

- **Type stability improvements** throughout the codebase
- **Reduced memory allocations** in hot paths
- **Optimized Unicode operations**
- **Efficient description matching algorithms**

### 📦 Dependencies

#### **New Dependencies**

- `Aqua = "0.8"`: Code quality and consistency checks
- `OrderedCollections = "1"`: Ordered data structures for testing

#### **Updated Compatibility**

- Julia `1.10+` (increased from `1.8+`)
- Updated all package compatibility bounds

### 🏗️ Project Structure

#### **New Directory Organization**

```text
src/
├── Core/           # Fundamental types and utilities
├── Exceptions/     # Enhanced error handling system
├── Unicode/        # Unicode character utilities
├── Descriptions/   # Description management
└── Extensions/     # Extension system

test/
├── suite/          # Modular test suites by functionality
├── extras/         # Example tests and diagnostics
└── src/           # Source-level integration tests

docs/
└── src/           # Modular documentation tutorials
```

#### **Extension System**

```text
ext/
├── CoveragePostprocessing.jl  # Coverage analysis
├── DocumenterReference.jl    # API documentation
└── TestRunner.jl             # Advanced test execution
```

### 🎯 Breaking Changes

See [BREAKING.md](BREAKING.md) for detailed migration guide.

### 🙏 Acknowledgments

This major release represents a significant investment in code quality, developer experience, and long-term maintainability. The modular architecture provides a solid foundation for future enhancements while maintaining backward compatibility where possible.

---

## [0.18.0-beta.1] - 2025-02-09

### 🚀 TestRunner Enhancements

#### **Advanced Progress Bar System**

- **Adaptive bar width**: Width equals total for ≤20 tests, fixed at 20 for >20 tests
- **Visual consistency**: Uses `█` (filled) and `░` (empty) characters without gaps
- **Smart failure detection**: Correctly detects both exceptions and `@test` assertion failures
- **Zero-padded indices**: Aligned test numbers for better readability

#### **Robust Failure Detection**

- **Before/after results scanning**: Compares testset results before and after eval
- **Recursive failure detection**: Scans nested testsets for `Test.Fail` and `Test.Error`
- **More reliable than `anynonpass`**: Works regardless of testset completion timing

#### **Enhanced User Experience**

- **Path prefix stripping**: Users can write `test/suite` or `suite` interchangeably
- **Guard against conflicts**: Prevents `test/` subdirectory in test directory
- **Comprehensive callbacks**: `on_test_start` and `on_test_done` with `TestRunInfo` context
- **Configurable progress**: Built-in progress bar with option for custom callbacks

#### **Professional Documentation**

- **Complete docstring overhaul**: All functions follow project documentation standards
- **Safe, runnable examples**: All examples use `julia-repl` with proper imports
- **Cross-reference resolution**: Fully qualified `@ref` links to prevent header conflicts
- **API reference reorganization**: Clean separation in `src/api/` without prefixes

### 📈 Documentation Improvements

#### **Better Organization**

- **User guides in `src/guide/`**: Clear separation from API reference
- **API reference in `src/api/`**: Auto-generated with clean filenames
- **Updated navigation**: Changed "Tutorials" to "User Guides" for clarity
- **Fixed cleanup**: Generated API files properly removed after build

### 🔧 Technical Improvements

#### **Code Quality**

- **Fixed `@ref` conflicts**: All TestRunner references now use fully qualified names
- **Enhanced error handling**: Better detection and reporting of test failures
- **Improved type safety**: Comprehensive type annotations throughout
- **Memory optimization**: Efficient progress bar rendering and failure detection

---

## [0.17.4] - Previous Release

### 📝 Previous Changes

- Stable version with basic exception handling
- Simple description management
- Basic Unicode utilities
- Foundation for Control Toolbox ecosystem

---

*For older versions, please refer to the git commit history.*
