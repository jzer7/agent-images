# ----------------------------------------------------------
# shell.mk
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

SHELLCHECK_VERSION ?= 0.12.0
SHFMT_VERSION      ?= 3.15.0

ifneq (,$(shell which shellcheck))
  SHELLCHECK_CMD ?= shellcheck
else ifneq (,$(shell which docker))
  SHELLCHECK_IMAGE := koalaman/shellcheck:v$(SHELLCHECK_VERSION)
  SHELLCHECK_CMD   ?= docker run --rm -i $(SHELLCHECK_IMAGE)
else
  $(error No suitable Shell linter found. Install 'shellcheck' or ensure 'docker' is available.)
endif

ifneq (,$(shell which shfmt))
  SHFMT_CMD ?= shfmt
else ifneq (,$(shell which docker))
  SHFMT_IMAGE := mvdan/shfmt:v$(SHFMT_VERSION)
  SHFMT_CMD   ?= docker run --rm -i $(SHFMT_IMAGE)
else
  $(error No suitable Shell formatter found. Install 'shfmt' or ensure 'docker' is available.)
endif

# ----------------------------------------------------------
# CONFIGURATION
# ----------------------------------------------------------

SHELL_IGNORES      ?= vendor
SHELL_IGNORE_PATTERNS ?= $(SHELL_IGNORES) $(addsuffix /%,$(SHELL_IGNORES))
SHELL_SCRIPTS      ?= $(filter-out $(SHELL_IGNORE_PATTERNS),$(wildcard *.sh */*.sh))

SHELLCHECK_ARGS    ?=
SHFMT_ARGS         ?=

# ----------------------------------------------------------
# STANDARD TARGETS
# ----------------------------------------------------------

.PHONY: setup build qa lint test format-check format-fix clean distclean

setup::
build::
qa::
lint::         sh-lint
test::
format-check:: sh-format-check
format-fix::   sh-format-fix
clean::
distclean::

# ----------------------------------------------------------
# QA
# ----------------------------------------------------------

.PHONY: sh-qa
sh-qa: sh-lint sh-format-check

# ----------------------------------------------------------
# LINT
# ----------------------------------------------------------

.PHONY: sh-lint
sh-lint:  ## ⚠️ Lint shell scripts with shellcheck
	@for sf in $(SHELL_SCRIPTS); do \
		echo "==> Linting $$sf"; \
		$(SHELLCHECK_CMD) $(SHELLCHECK_ARGS) "$$sf" || exit 1; \
	done

# ----------------------------------------------------------
# FORMAT
# ----------------------------------------------------------

.PHONY: sh-format-check sh-format-fix
sh-format-check:  ## 🎨 Check format of shell scripts with shfmt
	@echo "==> Checking format of $(SHELL_SCRIPTS)"
	$(SHFMT_CMD) -d $(SHFMT_ARGS) $(SHELL_SCRIPTS)

sh-format-fix:  ## 🎨 Format shell scripts with shfmt
	@echo "==> Formatting $(SHELL_SCRIPTS)"
	$(SHFMT_CMD) -w $(SHFMT_ARGS) $(SHELL_SCRIPTS)
