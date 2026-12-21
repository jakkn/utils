PREFIX ?= $(HOME)/.local
BASH_COMP = $(PREFIX)/share/bash-completion/completions
ZSH_COMP  = $(PREFIX)/share/zsh/site-functions

.PHONY: install uninstall check test
install:
	install -d $(DESTDIR)$(PREFIX)/bin $(DESTDIR)$(BASH_COMP) $(DESTDIR)$(ZSH_COMP)
	for f in bin/*; do install -m755 $$f $(DESTDIR)$(PREFIX)/bin/; done
	for f in completions/*.bash; do install -m644 $$f $(DESTDIR)$(BASH_COMP)/$$(basename $$f .bash); done
	for f in completions/_*; do install -m644 $$f $(DESTDIR)$(ZSH_COMP)/; done

# Removes only the files this repo installs, by name.
uninstall:
	for f in bin/*; do rm -f $(DESTDIR)$(PREFIX)/bin/$$(basename $$f); done
	for f in completions/*.bash; do rm -f $(DESTDIR)$(BASH_COMP)/$$(basename $$f .bash); done
	for f in completions/_*; do rm -f $(DESTDIR)$(ZSH_COMP)/$$(basename $$f); done

check:
	shellcheck bin/* completions/*.bash tests/run.sh
	bash -n bin/* completions/*.bash tests/run.sh
	@if command -v zsh >/dev/null; then for f in completions/_*; do zsh -n $$f || exit 1; done; else echo "zsh not installed, zsh completions not syntax-checked"; fi

test:
	bash tests/run.sh
