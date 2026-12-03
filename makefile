.PHONY: run run-local update

run:
	docker compose up -d --build

# The front end built against the ../BillerContracts checkout instead of the NuGet package
run-local:
	docker compose -f docker-compose.yml -f docker-compose.local-contracts.yml up -d --build

update:
	git reset --hard origin/master
	git fetch origin
	git checkout -f master
	$(MAKE) run
