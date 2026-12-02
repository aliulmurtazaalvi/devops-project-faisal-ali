SRC_DIR := src
OUT_DIR := out

SOURCES := $(wildcard $(SRC_DIR)/*.md)
OUTPUTS := $(patsubst $(SRC_DIR)/%.md,$(OUT_DIR)/%.html,$(SOURCES))

.PHONY: serve all check build test clean ci deps package

all: test

ci: clean deps check test package

deps: node_modules

node_modules: package-lock.json
	npm ci
	@touch node_modules

$(OUT_DIR):
	mkdir -p $(OUT_DIR)

$(OUT_DIR)/%.html: $(SRC_DIR)/%.md package-lock.json | $(OUT_DIR) node_modules
	@echo "  BUILD $< -> $@"
	@npm run --silent build -- $< $@

check:
	@if [ ! -d "$(SRC_DIR)" ] || [ -z "$(SOURCES)" ]; then \
		echo "ERROR: no .md files found in $(SRC_DIR)" >&2; exit 1; \
	fi
	@echo "CHECK: found $(words $(SOURCES)) source files in $(SRC_DIR)"

build: $(OUTPUTS)

lint: node_modules
	@npm run --silent lint
	@echo "LINT PASSED"

test: build
	@npm test --silent
	@echo "TEST PASSED"

package: test
	npm pack

coverage: build
	@mkdir -p coverage
	@node --test --experimental-test-coverage --test-reporter=spec --test-reporter-destination=stdout --test-reporter=lcov --test-reporter-destination=coverage/lcov.info

serve: build ## run the site as a service (settings from the environment)
	node tools/server.js

clean:
	rm -rf $(OUT_DIR) coverage *.tgz
