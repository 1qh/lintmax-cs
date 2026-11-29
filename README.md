# lintmax-cs

Maximum-strictness C#/.NET + XAML quality gate in one command. Zero per-project config. Designed for coding agents, not humans.

## The lintmax family

| Variant | Language | Command |
| --- | --- | --- |
| [lintmax](https://github.com/1qh/lintmax) | TypeScript and JavaScript | `lintmax` |
| [lintmax-go](https://github.com/1qh/lintmax-go) | Go | `lintmax-go` |
| [lintmax-py](https://github.com/1qh/lintmax-py) | Python | `lintmax-py` |
| [lintmax-rs](https://github.com/1qh/lintmax-rs) | Rust | `cargo lintmax` |
| [**lintmax-cs**](https://github.com/1qh/lintmax-cs) | C# and XAML | `lintmax-cs` |

Every variant is built to 1 contract: the same 4 commands, `ok` on success and detail only on failure, every rule at error or off, tools always at their latest release, and no per-project rule configuration. A variant that departs from it names the departure under Strictness policy.

## Why

The SDK analyzer configuration alone does not supply the bundled community analyzers or checks for XAML, shell scripts, workflows and other selected file types. `lintmax-cs` injects analyzer packages, error severity, nullable analysis and NuGet auditing into builds, then runs file tools and dependency checks. `fix` also runs CSharpier and analyzer fixes; `check` does not verify CSharpier layout.

## Install

```sh
dotnet tool install -g lintmax-cs # global .NET tool
bash install.sh # repository Bash installer; installs or updates the global tool
dotnet pack -c Release -o pack # local package preparation
dotnet tool install --tool-path ./lmtool-ci lintmax-cs --add-source pack # local package installation
```

The installer accepts an optional positional version and `LINTMAX_SOURCE`. External linter executables must be available on `PATH`; the installer does not install them. Registry availability and installation success are unproven by the source audit.

## Commands

| Command | Does |
| --- | --- |
| `lintmax-cs fix` | Autofix, then run the full gate in the current directory. |
| `lintmax-cs check` | Run the gate, with eligible green-cache reuse. |
| `lintmax-cs version` | Print the 3-part assembly version. |
| `lintmax-cs rules` | List literal explicit error entries and print a count summary to stderr; includes entries also declared off and does not enumerate enabled defaults. |

There is no default command: missing or unknown commands, including `--help` and `--version`, print usage and exit `2`.

Gate success prints `ok`, cached success prints `ok (cached)`, both exit `0`, and ordinary failures print details to stderr and exit `1`; enabled timing and fixer rollback messages can accompany success, while unhandled exception and cancellation exit codes are unproven.

## Automatic, never a command

- Analyzer dependencies float through `*` or `*-*` during builds/restores; there is no scheduled refresh or NuGet-cache purge. External linter executables have no automatic installation or update.
- `dprint` attempts plugin refresh through `latest.json` before file autofix and uncached gates, with a 6-hour local TTL. CI bypasses that TTL when refresh is reached; green hits skip refresh. Failed requests retain existing URLs silently and still stamp the attempt.
- CI attempts `dotnet tool update -g lintmax-cs` before `fix` and `check`, discards its result and does not restart. Local runs have no automatic self-update.
- The green cache has no TTL. It hashes the assembly version, bundled globalconfig and sorted eligible paths/contents for `.cs`, `.csproj`, `.xaml`, `.json`, `.md`, `.toml`, `.yml`, `.yaml`, `.sh`, `.props`, `.targets` and `.lintmaxignore`. Other gated types, `.editorconfig`, external tool versions, other bundled configs and environment values are omitted. A `check` hit skips refresh, builds, deprecation checks, file tools and comment/XML scans, but still runs staleness; `fix` never takes a hit.
- Staleness restores each eligible project and scans top-level packages with `dotnet list <project> package --outdated --format json`. Nonempty unequal resolved/latest version strings hard-fail unless exempted; there is no advisory category. Blank/non-object output or a missing projects list produces no findings. Restore/scan failures throw. The local 6-hour result cache keys on eligible `.csproj`, `.props` and `global.json` paths and modification times; it omits allowlist changes and does not re-filter cached findings.
- Nonempty `CI` or `GITHUB_ACTIONS`, except literal `0`, enables CI behavior: self-update, bypassed staleness-cache reads and bypassed plugin TTL. CI can still reuse the green cache. `LINTMAX_NO_CACHE` bypasses only green-cache hits.

## What runs

The uncached gate follows this order. File-tool rows in stage `3` launch concurrently in the listed order; nonzero exits fail the gate. Git candidates include tracked and nonignored untracked files; outside Git, membership is unrestricted. Fixed exclusions remove `obj`, `bin`, `.git` and `node_modules` directories. Checks use temporary mirrors.

| Stage | Tool | Covers | Enforces |
| --- | --- | --- | --- |
| 1 | `dprint` plugin refresh | Bundled plugin URLs | Attempts refresh under the policy above. |
| 2a, per project | `dotnet build` | Every eligible `.csproj` and its project-expanded sources | Release build, warnings as errors, injected analyzers, nullable analysis, documentation, ReferenceTrimmer and NuGetAudit for all dependencies at low severity and above. |
| 2b, after each build | `dotnet list package --deprecated --format json` | That project's packages | Failure or literal `"deprecationReasons"` in output fails. |
| 3 | `gitleaks` | Selected mirror files | Default secret rules plus bundled exclusions; archive depth `100`. |
| 3 | `editorconfig-checker` | Every selected file | Installed checker's policy. |
| 3 | `typos` | Every selected file | Spelling checks. |
| 3 | `dprint check` | `.json`, `.jsonc`, `.toml`, `.md`, `.markdown`, `.yml`, `.yaml`, `.css`, `.scss`, `.sass`, `.less`, `.html`, `.htm`, `.vue`, `.svelte`, `.astro`, `.graphql`, `.gql`, `.sql`, names starting `Dockerfile` | Bundled formatting plugins. |
| 3 | `shfmt` | `.sh` | `-d -s -ci -bn -sr -i 2`. |
| 3 | `shellcheck` | `.sh` | All checks through style severity. |
| 3 | `pwsh` / `PSScriptAnalyzer` | `.ps1` | Error, warning and information findings fail. |
| 3 | `xstyler` | `.xaml` | Passive formatting check. |
| 3 | `actionlint` | Root `.github/workflows/` YAML | Workflow checks, with root `.github/actionlint.yaml` when supplied. |
| 3 | `markdownlint-cli2` | `.md` | Bundled Markdown rules. |
| 3 | `yamllint` | `.yml`, `.yaml` | Bundled policy with `--strict`. |
| 3 | `taplo` | `.toml` | `lint`. |
| 3 | `hadolint` | Names starting `Dockerfile` | Strict labels; failure threshold style. |
| 3 | `biome` | `.js`, `.mjs`, `.cjs`, `.jsx`, `.ts`, `.tsx`, `.css`, `.scss`, `.html`, `.graphql` | Bundled recommended rules and assist; no warnings-as-errors flag. |
| 4 | Roslyn comment comparison | `.cs`, except `.g.cs` and `.g.i.cs` | Strippable comments fail; documentation, directives and comments with reason/license markers survive without pragma-attachment validation. |
| 5 | `XmlReader` | `.csproj`, `.props`, `.targets`, `.xml`, `.resx`, `.config` | Malformed XML fails; no separate XAML XML-reader pass. |
| 6, after clean linters | Dependency staleness scan | Eligible projects' top-level packages | Parsed non-exempt stale findings fail; green state is saved before this scan. |

The build injects SDK NetAnalyzers, `Roslynator.Analyzers`, `Roslynator.Formatting.Analyzers`, `Meziantou.Analyzer`, `SonarAnalyzer.CSharp`, `StyleCop.Analyzers`, `Microsoft.VisualStudio.Threading.Analyzers`, `Microsoft.CodeAnalysis.BannedApiAnalyzers`, `IDisposableAnalyzers`, `ErrorProne.NET.CoreAnalyzers`, `ErrorProne.NET.Structs`, `AsyncFixer` and `ReferenceTrimmer`.

Before the gate, `fix` strips ordinary C# comments, runs file autofixes, then runs `csharpier format`, `dotnet format style` and `dotnet format analyzers` in mirrors and copies changes back. Each style/analyzer fixer snapshots selected C# sources and restores them if a subsequent build fails; this rollback does not cover earlier transformations.

## Project inputs

- The current directory sets the root; there is no CLI path override. Git metadata controls candidate membership, but tracked files remain candidates even when ignored. Failed Git enumeration fails instead of widening selection.
- Root `.lintmaxignore` supplies trimmed path patterns for the file-tool pipeline only. It cannot change rules, C# builds, comment/XML scans, dependency scans or fixed exclusions; patterns need not describe generated files. Negation and full Git ignore syntax are unsupported.
- Root `.github/actionlint.yaml` configures the external workflow checker without changing other stages; the `.yml` alternative is not explicitly detected. The fact sheet identifies a runner-label example but does not provide its literal contents.
- Eligible `.csproj`, `.props`, `.targets`, `global.json` and NuGet settings retain external MSBuild/.NET semantics in mirrors; lintmax does not validate their entire schemas or prohibit later overrides. Only `.csproj`, `.props` and `global.json` enter the staleness manifest key.
- Root `Directory.Build.props` retains its XML and receives an injected import in the fix mirror; that mirrored file is excluded from copyback. Gate builds use `CustomBeforeMicrosoftCommonProps` instead.
- C# documentation, directives and reason/license-marker comments survive. Ordinary comments fail `check` and are stripped by `fix`; no validator requires inline evidence for suppressions.
- Tool-discovered configuration and vocabulary depend on installed executables; their discovery and merges are unproven. There is no lintmax vocabulary, allowed-character or rule-selection schema. Bundled policies are explicitly selected for Roslyn, `gitleaks`, `dprint`, `markdownlint`, `yamllint` and `biome`; conventional consumer config names are not explicitly selected as replacements.

Boolean controls below are enabled by any nonempty value except literal `0`.

| Variable | Effect |
| --- | --- |
| `CI` | Enables CI behavior. |
| `GITHUB_ACTIONS` | Enables CI behavior independently of `CI`. |
| `LINTMAX_NO_CACHE` | Bypasses green-cache hits only. |
| `LINTMAX_TIMING` | Prints total uncached linter-pipeline milliseconds to stderr. |
| `LINTMAX_SKIP_STALENESS` | Skips staleness before manifest, cache or restore work. |
| `LINTMAX_STALENESS_ALLOW` | Comma-separated, trimmed, case-insensitive package IDs exempted on fresh parsing; absent from the cache key. |
| `PATH` | Ordered external executable lookup. |
| `PATHEXT` | Windows executable suffix lookup; defaults to `.COM;.EXE;.BAT;.CMD`. |
| `LINTMAX_SOURCE` | Installer only: adds a package source when nonempty. |
| `GITHUB_REF_NAME`, `GITHUB_REPOSITORY` | Repository release-pruning helper inputs. |
| `REPO`, `KEEP_RUN_ID` | Repository CI-run-pruning helper inputs. |
| `NUGET_KEY` | Repository workflow NuGet publishing credential and condition. |
| `GH_TOKEN` | Repository workflow authentication for external `gh` pruning. |
| `DOTNET_ROOT`, `TOOLS`, `GITHUB_ENV` | Repository CI environment setup and packed-tool path propagation; local CI also exports `DOTNET_ROOT`. |
| `PWD` | Repository smoke helper's fallback built-DLL path. |
| `vars.RUNNER_LABEL` | GitHub workflow runner-selection variable, not an executable environment setting. |

## Strictness policy

- Error-or-off is the analyzer policy: general severity is error, with explicit forced entries and explicit disables. `biome` uses recommended rules without a warnings-as-errors flag; source does not establish every-rule coverage across tools.
- Floating analyzer packages inherit upstream changes through restore and the general severity setting; the explicit forced list does not enumerate every off-by-default rule. External-tool refresh and effective diagnostic precedence are unproven.
- Documented disables cite concrete conflicts, false positives or framework constraints, and the suppression policy permits evidenced reasons. Several existing disables have no stated local reason; comment retention does not validate that evidence.

## Earned disables

These are the stated reasons; missing reasons remain explicit.

| Rule | Reason |
| --- | --- |
| `IDE0055`, `IDE0130`, `MA0038` | No reason stated. |
| `MA0214` | Conflicts with `MA0215`; `MA0215` and `AsyncFixer01` agree on returning tasks. |
| `RCS1002`, `RCS1008`, `RCS1009`, `RCS1010`, `RCS1012`, `RCS1014`, `RCS1018`, `RCS1035`, `RCS1100`, `RCS1101`, `RCS1176`, `RCS1177` | No reason stated. |
| `S1451`, `S4055`, `RCS1260`, `RCS1036` | No reason stated. |
| `SA1000`, `SA1001`, `SA1002`, `SA1003`, `SA1009`, `SA1012`, `SA1013`, `SA1028`, `SA1107`, `SA1111`, `SA1116`, `SA1118`, `SA1137`, `SA1200`, `SA1500`, `SA1501`, `SA1502`, `SA1503`, `SA1513`, `SA1515`, `SA1516`, `SA1633`, `SA1634`, `SA1635`, `SA1636`, `SA1637`, `SA1638`, `SA1640`, `SA1641` | No reason stated. |
| `RCS1051` | Condition parentheses conflict with `SA1119` and CSharpier. |
| `IDE0090` | Target-typed creation conflicts with `RCS1250`. |
| `RCS1231` | False positive on by-value `CancellationToken` design. |
| `S1309` | Conflicts with evidenced inline pragma suppressions. |
| `RCS1223` | Cosmetic `DebuggerDisplay` requirement. |
| `MA0174` | Explicit record class conflicts with `MA0175` plain record. |
| `MA0211` | Multiline summaries conflict with `MA0177` single-line summaries. |
| `MVVMTK0056` | Property recommendation rewrites working field-keyword/custom setters for style or micro-optimization. |
| `RCS1016` | Body style oscillates against `IDE0022`/`IDE0025` at CSharpier width boundaries. |
| `S4018` | Flags explicit-result-type generic idioms such as `Deserialize<T>`. |
| `CA5392` | Flags SDK-generated WinUI bootstrap P/Invoke; source calls for revisiting if handwritten imports are added. |
| `CA1515` | Public WinUI XAML codegen conflicts with internal code-behind. |
| `CA1501` | WinUI framework hierarchies are inherently deep. |
| `RCS1250` | Explicit creation conflicts with `IDE0028`/`IDE0300` and overlaps `IDE0090`. |
| `MD013`, `MD033`, `MD041` | Disabled in `assets/.markdownlint.jsonc`; no reason stated. |
| `line-length`, `document-start`, `truthy` | Disabled in `assets/.yamllint.yaml`; no reason stated. |
| `gitleaks` path allowlist | Excludes build output, vendored dependencies and VCS internals. |
| `MA0045` | Local pragma: synchronous cancellation-event signature. |
| `CA1859` | Local pragma: preserves `IReadOnlyList` because `CA1002` forbids returning `List<T>`. |
| `IDISP004` | Local pragma: false positive on a foreach-disposed `JsonElement` enumerator. |

Analyzer disables live in `assets/lintmax.globalconfig`; several IDs also have explicit error entries, which `rules` still prints. Effective duplicate-entry precedence is unproven. `CA1062` is narrowed to public API surface rather than disabled, to avoid private-method argument-validation ceremony. Bundled `dprint` and `biome` path exclusions have no per-entry reasons.

## License

MIT — see `LICENSE`.
