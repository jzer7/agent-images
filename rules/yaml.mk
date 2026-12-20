# ----------------------------------------------------------
# yaml.mk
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

YAMLLINT_VERSION ?= 1.38.0
YAMLFMT_VERSION  ?= 0.21.0

ifneq (,$(shell which yamllint))
  YAMLLINT ?= yamllint
else ifneq (,$(shell which uvx))
  YAMLLINT ?= uvx yamllint@$(YAMLLINT_VERSION)
else
  $(error No suitable YAML linter found. Install 'yamllint' or ensure 'uvx' is available.)
endif

ifneq (,$(shell which yamlfmt))
  YAMLFMT ?= yamlfmt
else ifneq (,$(shell which go))
  YAMLFMT ?= go run github.com/google/yamlfmt/cmd/yamlfmt@v$(YAMLFMT_VERSION)
else
  $(error "No suitable YAML formatter found. Please install 'yamlfmt' or ensure 'go' is available.")
endif

# ----------------------------------------------------------
# CONFIGURATION
# ----------------------------------------------------------

# For all YAML tools
YAML_IGNORES        ?=
YAML_IGNORES        += .cache .git .specstory .venv node_modules vendor

# For yamllint
YAMLLINT_ARGS       ?=
YAMLLINT_TARGETS    ?= .

# For yamlfmt
YAMLFMT_ARGS        ?=
YAMLFMT_EXCLUDES    ?= $(patsubst %,-exclude %,$(YAML_IGNORES))
YAMLFMT_TARGETS     ?= '**/*.{yaml,yml}'

# ----------------------------------------------------------
# STANDARD TARGETS
# ----------------------------------------------------------

.PHONY: setup build qa lint test format-check format-fix clean distclean

setup::
build::
qa::
lint::         yaml-lint
test::
format-check:: yaml-format-check
format-fix::   yaml-format-fix
clean::
distclean::

# ----------------------------------------------------------
# SETUP
# ----------------------------------------------------------


# ----------------------------------------------------------
# QA
# ----------------------------------------------------------

.PHONY: yaml-qa
yaml-qa: yaml-lint yaml-format-check

# ----------------------------------------------------------
# LINT
# ----------------------------------------------------------

.PHONY: yaml-lint
yaml-lint:  ## 🧹 Lint YAML files
	@$(INFO) "Linting YAML files..."
	$(YAMLLINT) $(YAMLLINT_ARGS) $(YAMLLINT_TARGETS)

# ----------------------------------------------------------
# FORMAT
# ----------------------------------------------------------

.PHONY: yaml-format-check
yaml-format-check:  ## 🎨 Check YAML formatting
	@$(INFO) "Checking YAML formatting..."
	$(YAMLFMT) -lint -dstar -gitignore_excludes $(YAMLFMT_EXCLUDES) $(YAMLFMT_ARGS) $(YAMLFMT_TARGETS)

.PHONY: yaml-format-fix
yaml-format-fix: yaml-lint  ## 🎨 Fix YAML formatting
	@$(INFO) "Fixing YAML formatting..."
	$(YAMLFMT) -dstar -gitignore_excludes $(YAMLFMT_EXCLUDES) $(YAMLFMT_ARGS) $(YAMLFMT_TARGETS)

# ----------------------------------------------------------
# TEST
# ----------------------------------------------------------


# ----------------------------------------------------------
# BUILD
# ----------------------------------------------------------


# ----------------------------------------------------------
# CLEAN UP
# ----------------------------------------------------------
