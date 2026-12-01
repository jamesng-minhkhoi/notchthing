.PHONY: test validate verify sim web run

PLUGIN ?= habit-tracker

test:
	@cd apps/macos && swift test
	@cd packages/sdk && npm test

validate:
	@for dir in plugins/*/; do node packages/cli/bin/notchthing.mjs validate "$$dir"; done

verify:
	@./scripts/verify.sh

sim:
	@node packages/cli/bin/notchthing.mjs dev plugins/$(PLUGIN) --preview

web:
	@cd apps/web && npm run dev

run:
	@cd apps/macos && swift run
