# ----------------------------------------------------------
# markdown.mk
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

MARKDOWNLINT_VERSION ?= 0.24.2
PRETTIER_VERSION     ?= 3.10.2

# Pick the first one available
ifneq (,$(shell which markdownlint-cli2))
  MARKDOWNLINT := markdownlint-cli2
else ifneq (,$(shell which bunx))
  MARKDOWNLINT := bunx markdownlint-cli2@$(MARKDOWNLINT_VERSION)
else ifneq (,$(shell which npx))
  MARKDOWNLINT := npx markdownlint-cli2@$(MARKDOWNLINT_VERSION)
else
  $(error "No suitable Markdown linter found. Please install 'markdownlint-cli2' globally or ensure 'bunx' or 'npx' is available.")
endif

# Pick the first one available
ifneq (,$(shell which prettier))
  PRETTIER := prettier
else ifneq (,$(shell which bunx))
  PRETTIER := bunx prettier@$(PRETTIER_VERSION)
else ifneq (,$(shell which npx))
  PRETTIER := npx prettier@$(PRETTIER_VERSION)
else
  $(error "No suitable Markdown formatter found. Please install 'prettier' globally or ensure 'bunx' or 'npx' is available.")
endif

# ----------------------------------------------------------
# CONFIGURATION
# ----------------------------------------------------------

# For all markdown tools
MARKDOWN_IGNORES        ?=
MARKDOWN_IGNORES        += .cache .remember .specstory .venv node_modules vendor

# For markdownlint-cli2
MARKDOWNLINT_ARGS       ?=
MARKDOWNLINT_IGNORES    ?= $(patsubst %,'!%',$(MARKDOWN_IGNORES))

# For prettier
PRETTIER_ARGS           ?=
PRETTIER_IGNORES        ?= $(patsubst %,'!%',$(MARKDOWN_IGNORES))

# ----------------------------------------------------------
# STANDARD TARGETS
# ----------------------------------------------------------

.PHONY: all setup build qa lint test format-check format-fix clean distclean

setup::
build::
qa::
lint::         md-lint
test::
format-check:: md-format-check
format-fix::   md-format-fix
clean::
distclean::

# ----------------------------------------------------------
# SETUP
# ----------------------------------------------------------


# ----------------------------------------------------------
# QA
# ----------------------------------------------------------

.PHONY: md-qa
md-qa: md-lint md-format-check

# ----------------------------------------------------------
# LINT
# ----------------------------------------------------------

.PHONY: md-lint
md-lint:  ## 🧹 Lint Markdown files
	@$(INFO) "Linting Markdown files..."
	$(MARKDOWNLINT) $(MARKDOWNLINT_ARGS) '**/*.md' $(MARKDOWNLINT_IGNORES)

# ----------------------------------------------------------
# FORMAT
# ----------------------------------------------------------

.PHONY: md-format-check
md-format-check:  ## 🎨 Check Markdown formatting
	@$(INFO) "Checking Markdown formatting..."
	$(PRETTIER) $(PRETTIER_ARGS) --check '**/*.md' $(PRETTIER_IGNORES)

.PHONY: md-format-fix
md-format-fix: md-lint  ## 🎨 Fix Markdown formatting
	@$(INFO) "Fixing Markdown formatting..."
	$(PRETTIER) $(PRETTIER_ARGS) --write '**/*.md' $(PRETTIER_IGNORES)

# ----------------------------------------------------------
# TEST
# ----------------------------------------------------------


# ----------------------------------------------------------
# BUILD
# ----------------------------------------------------------


# ----------------------------------------------------------
# CLEAN UP
# ----------------------------------------------------------
