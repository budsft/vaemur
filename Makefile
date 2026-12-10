# Install layout shared by the Arch and Debian packages.
PREFIX ?= /usr
DESTDIR ?=
BIN ?= target/release/vaemur
ICON_SIZES := 16 22 24 32 48 64 128 256 512

.PHONY: build install

build:
	cargo build --release --locked

install:
	install -Dm755 $(BIN) $(DESTDIR)$(PREFIX)/bin/vaemur
	install -Dm644 data/io.github.budsft.vaemur.desktop $(DESTDIR)$(PREFIX)/share/applications/io.github.budsft.vaemur.desktop
	install -Dm644 data/io.github.budsft.vaemur.metainfo.xml $(DESTDIR)$(PREFIX)/share/metainfo/io.github.budsft.vaemur.metainfo.xml
	install -Dm644 data/vaemur.1 $(DESTDIR)$(PREFIX)/share/man/man1/vaemur.1
	for s in $(ICON_SIZES); do \
		install -Dm644 assets/icons/$${s}x$${s}/io.github.budsft.vaemur.png \
			$(DESTDIR)$(PREFIX)/share/icons/hicolor/$${s}x$${s}/apps/io.github.budsft.vaemur.png; \
	done
