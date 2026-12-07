# BillerFrontEnd

Blazor Server UI for the Biller API. One owner, runs in docker compose next to Biller.

## Stack
- .NET 10 Blazor with interactive server rendering and QuickGrid. No Fluent UI: the old
  `Microsoft.Fast.Components.FluentUI` package was removed in BIL-94 (no component used it).
- All API calls go through the `BillerContracts.Clients` NuGet package (`src/FrontEnd/FrontEnd.csproj`),
  configured by `ClientsOptions`: `appsettings.Prod.json` (`make run`, inside compose) and
  `appsettings.Dev.json` (Biller's test stack, which also sets the URLs itself) use
  `http://webapi:8070/...`; every other environment inherits `http://127.0.0.1:8090/...` (the API's
  host port) from `appsettings.json`.
- **AutoMapper is not allowed** (in any Biller repo), nor any other mapping library. Map with
  hand-written `ToUpdateRequest()` extension methods in `src/FrontEnd/MappingProfiles/` that set every
  property, each with a test in `tests/FrontEnd.Tests/MappingProfiles/` (BIL-91).
- Tests: `tests/FrontEnd.Tests` (xUnit v3, AwesomeAssertions), run in CI after the build. Page tests
  with bUnit come with BIL-87.
- `src/Domain`: `AppFilter` and `NotFoundException`. API errors arrive as `ClientAPIException` with an
  `ErrorModel` from BillerContracts; `AppErrorBoundary` (`Components/Layout/`) shows them in place of the
  page, with the text from `Capabilities/ErrorMessages.cs`.

## Where things go
- Pages: `src/FrontEnd/Components/Pages/<Resource>/`, named `<Resource>s.razor` (list), `<Resource>s_add`,
  `<Resource>s_id`, `<Resource>s_update`. A list of a parent's rows goes on the parent's `_id` page.
- Layout: `src/FrontEnd/Components/Layout/`.
- Server-paged grids: a `GridPaging` (`Capabilities/`) per grid with `PageSizeSelect`, and one
  `PagedGridsUrl` per page that keeps every grid's page and page size in the URL, as in `Invoices.razor`:
  `[SupplyParameterFromQuery]` properties (without them a query-only change doesn't reach the page),
  `GridPaging.Apply` in `OnParametersSetAsync` when `UrlChanged()`, `Rendered` after the first render,
  `Write` in each `ItemsProvider`.

## Conventions
- Call the API only through the clients; don't build URLs in pages.
- Biller owns validation and stored totals. A total shown on a page must match the API's `TotalPrice`.
  The one exception is `Invoices_update.razor`: it shows the total after saving, from the item
  version each line has selected, because each invoice item shows the name of the version it names
  and the invoice customer's price at that version (BIL-85, BIL-124). Every line it saves sends a version: a line keeps its own until the owner
  refreshes it or picks another, and a newly picked item gets its current version.
- Only the mapping methods have tests so far (pages come with BIL-87), so check changed pages in the
  browser.
- Don't add comments (Razor `@* *@`, HTML `<!-- -->`, C# `//`) or hint text on pages without asking the
  owner first.
- A handler that must not run while data loads, or without a required value, checks that itself
  (`if (...) return;`). `disabled` on a button only changes what the user sees: a click can reach the
  server before the disabled render does.
- Update `README.md` in the same change when the change makes it wrong: a new or changed command,
  setting, port, endpoint group, package, or project layout. And `docs/README_lt.md`, its Lithuanian
  translation, with it.
- Plans for work only in this repo go in `docs/plans/BIL-<n>-<slug>.md` here. Plans that change
  several repos live in Biller's `docs/plans/`.
- Before reading, comparing or using another Biller repo, put it on the branch with this branch's
  name, else on up-to-date master:
  `bash ../Biller/.claude/skills/_sync-repos/scripts/sync-repos.sh --branch "$(git branch --show-current)" Biller BillerContracts BillioIntegrationTest`
  (add `--sync` to switch and fast-forward).

## Package limits
Every Biller repo has these limits. Keep them when updating packages.
- Target `net10.0`. A package whose newest version needs a newer .NET stays on the last version that
  supports `net10.0`, until all four repos move .NET together.
- QuestPDF: Community licence only (`LicenseType.Community`). Before an update, check that the
  business still qualifies (under USD 1M revenue, not public sector or publicly traded) and read the
  new version's licence.
- Assertions: AwesomeAssertions (Apache 2.0). Don't add FluentAssertions back: v8+ needs a paid
  licence for commercial use.
- Moq: below 4.20.0, pinned as `[4.18.4,4.20.0)` (4.20.0 added SponsorLink build-time telemetry).
- xUnit: `xunit.v3.mtp-off`, not `xunit.v3`. The .NET 10 SDK's `dotnet test` doesn't run xUnit's
  default Microsoft.Testing.Platform runner through VSTest, and the test scripts rely on VSTest.
- Before taking a new major version, read its release notes and check its licence.

## Running
Start Biller first (`docker compose up -d --build` in `../Biller`): this compose file joins Biller's
`billio_network`. Then `docker compose up -d --build` here (or `make run`). UI at http://localhost:8080.

## Before a PR
1. `dotnet build BillerFrontEnd.sln -c Release`, then `dotnet test BillerFrontEnd.sln --no-build -c Release`.
   Paste the `Build succeeded` / error lines and the `Passed!` / `Failed!` line. Both must pass:
   don't open a PR, or push code to one, with a build error or a failing test. CI runs the same tests.
2. Open each changed page against a running Biller and say what you checked.
3. Check `README.md` and `docs/README_lt.md` against the diff, and update both when the change makes them wrong.
4. Run `/code-review high` on the branch on Opus at high effort (when the session runs another model
   or a lower effort, start a general-purpose agent with `model: opus` and `effort: high` that runs
   it), and tell it to follow `REVIEW.md`. Fix Important findings,
   answer the rest, at most 3 rounds.
5. Fill `.github/pull_request_template.md`.
