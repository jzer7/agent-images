# ----------------------------------------------------------
# Makefile boilerplate
# ----------------------------------------------------------

# ----------------------------------------------------------
# Common symbols
# ----------------------------------------------------------

_EM_OK   = ✅
_EM_ERR  = ❌
_EM_WARN = ⚠️
_EM_CMD  = 🔹
_EM_INFO = ℹ️

_L_BROWSE = 🏄
_L_BUILD = 🚜️
_L_CLEAN = 🧹
_L_CONTAINER = 📦
_L_DEV = 🧑‍💻
_L_FORMAT = 🎨
_L_HELP = ❓
_L_IMAGES = 🖼️
_L_PACKAGE = 🎁
_L_PREVIEW = 👀
_L_QA = ✅ é
_L_SETUP = 🛠
_L_TEST = 🧪

# ----------------------------------------------------------
# Message formats
# ----------------------------------------------------------

_C_CYAN  = $(shell tput setaf 6)
_C_GREEN = $(shell tput setaf 2)
_C_OFF   = $(shell tput sgr0)

_PREFIX  ?= ::
INFO     = echo "$(_C_GREEN)$(_PREFIX)$(_C_OFF)"

# ----------------------------------------------------------
# Help output
# ----------------------------------------------------------

.PHONY: help
help: ## ❓ Display help information for Makefile targets
	@echo "Available targets:"
	@awk 'BEGIN {FS = ":.*?## "} /^[a-zA-Z0-9._-]+:.*?## / {printf "  $(_C_CYAN)%-30s$(_C_OFF) %s\n", $$1, $$2}' $(MAKEFILE_LIST)

# ----------------------------------------------------------
# Precautions
# ----------------------------------------------------------

RM ?= rm -f
