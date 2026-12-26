# BillerFrontEnd

[Lietuviškai](docs/README_lt.md)

The web UI of Biller: a Blazor Server app for users, sellers, invoice series, customers, items and
invoices, including downloading invoice and act PDFs. It has no database of its own. Every page
reads and writes through the Biller API.

## The four repos

| Repo | What it is |
|---|---|
| [Biller](https://github.com/aldisadom/Biller) | The API, the database migrations and the PDFs |
| [BillerContracts](https://github.com/aldisadom/BillerContracts) | Request and response records, enums and typed HTTP clients, published as the `BillerContracts` and `BillerContracts.Clients` NuGet packages |
| [BillerFrontEnd](https://github.com/aldisadom/BillerFrontEnd) | The Blazor UI. It calls the API through `BillerContracts.Clients` |
| [BillioIntegrationTest](https://github.com/aldisadom/BillioIntegrationTest) | Tests that call a running API over HTTP |

## Prerequisites

- [.NET 10 SDK](https://dotnet.microsoft.com/download)
- [Docker](https://www.docker.com/get-started) with Docker Compose
- A running Biller API

## Run

Start Biller first: this compose file joins Biller's `billio_network`, which Biller's compose creates.

```sh
docker compose up -d --build    # in ../Biller
docker compose up -d --build    # here, or: make run
```

The UI is at http://localhost:8080. The port is published on `127.0.0.1` only: it answers on the PC
itself, not on its network.

`make update` is for the PC the app is deployed on: it deploys the newest version on `master`
(below).

### Versions

Each master that passes CI gets a git tag, its version: `YYYY.MM.DD-<short sha>`, e.g.
`2026.12.07-f6d8fcd` (list them with `git tag` or on GitHub). After a merge, wait for master's CI
run (its "Tag the version" job): until then `make update` deploys the version before.

```sh
make run VERSION=<version>    # check out that version, build and start it; also to go back
make update                   # make run VERSION=<newest version on master>
```

`make run VERSION=<version>` fetches the tags, checks the version out (changes to tracked files are
lost, and so is an untracked file at a path the version tracks), builds and starts it, and adds a
line `<UTC time> <version>` to `deployed.log`. The checkout stays on that tag. Other untracked files
stay. One in a project under `src/` is built into the UI (an untracked `.razor` or `.cs` file is
compiled in), unless `.dockerignore` leaves it out (`bin/`, `obj/` and others). Make reads the
makefile before it checks out the version, so a change to the makefile takes effect from the deploy
after the one that brings it. To see which API version ran with a front-end version, compare the
times in this `deployed.log` and Biller's (Biller's README, "Versions").

Without Docker, `dotnet run --project src/FrontEnd` serves http://localhost:5115
(`src/FrontEnd/Properties/launchSettings.json`) and uses the `appsettings.json` addresses below, so
Biller still has to answer on port 8090, which is its Docker Compose stack.

### Local BillerContracts

To work with clients that aren't published yet, keep the `BillerContracts` checkout next to this
one (`../BillerContracts`) and create an empty `.local-contracts` file in this repo's root (it is
git-ignored). Visual Studio, `dotnet build`, `dotnet test` and `dotnet run` then build against
`../BillerContracts/Clients` instead of the NuGet package. Run the container with `make run-local`
(`docker compose -f docker-compose.yml -f docker-compose.local-contracts.yml up -d --build`). Delete
`.local-contracts` to go back to the package. `make run`, `make update` and CI always use the
package. Biller works the same way (its README, "Local BillerContracts").

## Build and test

```sh
dotnet build BillerFrontEnd.sln -c Release
dotnet test BillerFrontEnd.sln --no-build -c Release
```

The tests cover the mapping methods. Pages have no tests yet, so a changed page is checked in the
browser against a running Biller.

CI (`.github/workflows/build.yml`) builds and runs the tests; on master, a run that passes also tags
the version (Versions).

## Configuration

The API's addresses are in `ClientsOptions`, one URL per resource:

- `src/FrontEnd/appsettings.LocalDocker.json` (Docker Compose): `http://webapi:8070/...`, the API's
  container on the shared network.
- `src/FrontEnd/appsettings.json` (every other environment): `http://127.0.0.1:8090/...`, the API's
  port on the host.

## Where things go

- `src/FrontEnd/Components/Pages/`: one folder per resource with its pages: the list
  (`Customers.razor`), `_add`, `_id` (details) and `_update`. The folder names aren't uniform
  (`Customer/`, `Invoice/`, `Seller/`, but `Items/`, `Users/`, `Series/`); the files start with the
  plural. `Series/` has only the add and update pages: the series list is on the seller's details
  page. `Users/` also has the login page, and `Invoice/` has `InvoiceStatusLabel.razor`, a component
  the pages share. `Home.razor` and `Error.razor` are beside the folders.
- `src/FrontEnd/Components/Layout/`: the layout and the error display.
- `src/FrontEnd/MappingProfiles/`: hand-written methods that turn a response into an update request.
- `src/FrontEnd/Capabilities/`: paging, error texts and client helpers.
- `src/Domain`: `AppFilter` and `NotFoundException`.
- `tests/FrontEnd.Tests`: unit tests.

The conventions, package limits and review rules are in [CLAUDE.md](CLAUDE.md) and [REVIEW.md](REVIEW.md).

## Licence

MIT, see [LICENSE.txt](LICENSE.txt).
