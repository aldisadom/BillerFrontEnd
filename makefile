.PHONY: run run-local update

# make run: builds and runs this checkout. make run VERSION=<tag>: checks out that version first
# and adds it to deployed.log. Going back to an older version is make run VERSION=<older tag>.
run:
ifdef VERSION
	git fetch --tags origin
	git checkout -f $(VERSION)
	docker compose up -d --build
	echo "$$(date -u '+%F %T') $(VERSION)" >> deployed.log
else
	docker compose up -d --build
endif

# The front end built against the ../BillerContracts checkout instead of the NuGet package
run-local:
	docker compose -f docker-compose.yml -f docker-compose.local-contracts.yml up -d --build

# Deploys the newest version (tag) on master
update:
	git fetch --tags origin
	v=$$(git describe --tags --abbrev=0 origin/master) && $(MAKE) run VERSION=$$v
