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

## Writing code
Write code that a simplification pass would leave as it is. Clear beats short.
- Reuse first. Before writing a helper, query, check or mapping, look for one in this repo (the
  same layer of an existing feature), in .NET and in the framework, and use it. Don't hand-build
  what the framework or the database already guarantees.
- The smallest change that does the task: no type, layer, interface, option, parameter or wrapper
  it doesn't need, and no helper with one caller unless it names a concept. Change only the code
  the task touches; name other improvements in the reply instead of making them.
- Reuse before copying: when a method or record already does the job, use it instead of adding a
  near-copy with small differences or a `bool` that switches behaviour. A new resource's pages are
  not near-copies: it gets its own `<Resource>s`, `_add`, `_id` and `_update` pages like Items,
  with the shared paging pieces (`PagedGridsUrl`, `PagedClientExtensions`).
- No duplicate state: inside a class or page, don't keep a field that only mirrors another one
  (a flag next to the value it tests, a count next to its list); compute it where it's used.
  A new column, table or saved copy is a design decision: add one only when the plan or this
  file says so.
- Flat control flow: guard clauses and early returns, at most two levels of nesting, no nested
  ternaries (a `switch` expression or `if`/`else` instead). Readable steps over dense one-liners.
- The codebase's words: name a value after its type and the domain (`invoiceEntities`, `Sellers`,
  "version"), not after the conversation or the task. No generic name for a value of a known type:
  an invoice item is `invoiceItem`, never `item`; no `result` or `data`. A generic name stays only
  where the type is generic (`QueryPage<T>` returns `Items`); a lambda parameter may be one or two
  letters (`i`, `ii`). Rename existing names only in code the task changes.
- Types, not strings: the existing enums and constants and `nameof`, not raw strings or magic numbers.
  In tests an expected message or number never comes from the constant the code uses: write the
  spec's literal, or take it from the request or the test's own data.
- One job per method and class, in the place this file says it goes.
- Fetch what a request needs in one call: filter, page and join where the data is (SQL, the API).
  No call per row, no loading a list to find one row. Don't add checks the operation already makes
  (a constraint, an affected-row count, the API's 404) beyond what the existing features do.
- Async all the way: `await`, never `.Result` or `.Wait()`.
- An error never stops the application. Throw, and let the exception reach the code that handles
  it: in the API the error middleware (`ErrorChecking`), which logs it and answers with the right
  status code and message; in a background job its loop, which logs it and carries on; in the front
  end the error boundary, which logs it and shows a message. Add no other `catch` that only logs,
  rethrows or returns a default. A `catch` that turns an exception into a check's answer is fine
  (`EmailValidator` returns false, so the request gets 400), and so is one that logs the error of a
  call a newer call replaced and drops it (`Customers_add.razor`).
- In scripts and makefiles every failure is either fatal or handled where it happens. A command
  whose result later steps need stops the run (`&&`, `|| exit 1`). A command allowed to fail says
  so: it is a condition (`if`, `&&`, `||`), or it has `|| <fallback>` that warns when the run goes
  on with older data (`sync-repos.sh`: "fetch failed, using the last fetched state"). No pipe or
  `$(...)` hides any other failure.
- No dead code: remove the usings, parameters, methods and files the change left unused (search the
  repo first), and leave no commented-out code. A public type or member of BillerContracts is its
  API, used by the other repos: removing, renaming or reshaping one is a breaking change (a major
  version, BillerContracts' Conventions), never a cleanup; name it in the reply instead.
- Comments, where this file allows them, say why, never what the code already says, and carry no
  history ("changed in BIL-x"): git has it. XML docs where the project requires them.
- Never simplify away a safety check (validation, ownership, a data-loss guard), and never loosen an
  assert, skip a test or weaken a type to make code pass.
- Before calling code done, read the diff once as a reviewer with these rules and fix what it finds.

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
