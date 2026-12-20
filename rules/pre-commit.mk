# ----------------------------------------------------------
# pre-commit.mk
# ----------------------------------------------------------

# ----------------------------------------------------------
# PRE-FLIGHT CHECK
# ----------------------------------------------------------

ifeq ($(value INFO),)
$(error var `INFO` is missing or empty. Include rules `common.mk` before these rules)
endif

# ----------------------------------------------------------
# TOOLS
# ----------------------------------------------------------

-include $(TOP)/.tool-versions

ifeq (,$(shell which uvx))
  $(error These makefile targets need 'uvx'. Ensure 'uv' is available.)
endif

PRE_COMMIT_VERSION ?= 4.2.0
PRE_COMMIT         ?= uvx pre-commit@$(PRE_COMMIT_VERSION)

# ----------------------------------------------------------
# CONFIGURATION
# ----------------------------------------------------------

# ----------------------------------------------------------
# STANDARD TARGETS
# ----------------------------------------------------------

.PHONY: setup build qa lint test format-check format-fix clean distclean

setup::        pc-setup
build::
qa::           pc-qa
lint::
test::
format-check::
format-fix::
clean::
distclean::

# ----------------------------------------------------------
# SETUP
# ----------------------------------------------------------

.PHONY: pc-setup
pc-setup: ## 🛠  Install pre-commit git hooks
	@$(INFO) "Install pre-commit git hooks"
	$(PRE_COMMIT) validate-config
	$(PRE_COMMIT) run -a || true

.PHONY: pc-update
pc-update: ## 🛠  Update pre-commit tools
	@$(INFO) "Update pre-commit tools"
	$(PRE_COMMIT) validate-config
	$(PRE_COMMIT) autoupdate

# ----------------------------------------------------------
# QA
# ----------------------------------------------------------

.PHONY: pc-qa
pc-qa: ## ✅ Validate the pre-commit configuration
	@$(INFO) "Validate the pre-commit configuration"
	$(PRE_COMMIT) validate-config

.PHONY: pc-run
pc-run: ## ✅ Run all pre-commit hooks across the project (LENGTHY)
	@$(INFO) "Run pre-commit hooks across the entire project"
	$(PRE_COMMIT) run -a

# ----------------------------------------------------------
# LINT
# ----------------------------------------------------------

# ----------------------------------------------------------
# FORMATTING
# ----------------------------------------------------------

# ----------------------------------------------------------
# TESTS
# ----------------------------------------------------------

# ----------------------------------------------------------
# BUILD
# ----------------------------------------------------------

# ----------------------------------------------------------
# CLEAN UP
# ----------------------------------------------------------
