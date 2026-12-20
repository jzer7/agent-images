# ----------------------------------------------------------
# docker.mk
# ----------------------------------------------------------

# ----------------------------------------------------------
# PRE-FLIGHT CHECK
# ----------------------------------------------------------

# ----------------------------------------------------------
# TOOLS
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

# ----------------------------------------------------------
# Variables
# ----------------------------------------------------------

BUILDX_CACHE_DIR ?= $(TOP)/.cache/buildx
ifeq ($(origin BUILDX_EXTRA_ARGS),undefined)
  BUILDX_EXTRA_ARGS = --cache-from=type=local,src=$(BUILDX_CACHE_DIR) --cache-to=type=local,dest=$(BUILDX_CACHE_DIR),mode=max
endif

