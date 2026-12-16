# ----------------------------------------------------------
# Purpose:
#   At runtime, detect tools in the system or fallback to
#   alternatives (Docker containers, bunx, npx).
#
#		It read versions from environment variables or '.tool-versions'.
#
#   It does not install the tools permanently. For that, use 'install-tools.sh'.
#
# Sets variables:
#   HADOLINT_CMD
# ----------------------------------------------------------

-include $(TOP)/.tool-versions

HADOLINT_VERSION      ?= 2.16.1

# ----------------------------------------------------------
# Linters
# ----------------------------------------------------------

# Pick the first one available (local, or container)
ifneq (,$(shell which hadolint))
  HADOLINT_CMD := hadolint
else ifneq (,$(shell which docker))
  HADOLINT_IMAGE  := hadolint/hadolint:v$(HADOLINT_VERSION)
  HADOLINT_CMD := docker run --rm -i $(HADOLINT_IMAGE) hadolint
else
  $(warning "No suitable Docker linter found. Please install 'hadolint' or ensure 'docker' is globally available.")
endif
