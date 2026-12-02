BIN := sinty-timedate
DAEMON := sinty-timedated
PREFIX ?= /usr
FOUNDATION ?= foundation
OUT ?= build
FOUNDATIONC ?= foundationc

.PHONY: all build test check install clean

all: build

build:
	$(FOUNDATION) build . -o $(OUT)

test:
	TZ=Europe/Rome $(FOUNDATION) test .

check:
	$(FOUNDATIONC) format --check core && $(FOUNDATIONC) lint core
	$(FOUNDATIONC) format --check sinty-timedate && $(FOUNDATIONC) lint sinty-timedate
	$(FOUNDATIONC) format --check sinty-timedated && $(FOUNDATIONC) lint sinty-timedated

install: build
	install -Dm755 $(OUT)/$(BIN) $(DESTDIR)$(PREFIX)/bin/$(BIN)
	install -Dm755 $(OUT)/$(DAEMON) $(DESTDIR)$(PREFIX)/libexec/$(DAEMON)
	install -Dm644 packaging/org.freedesktop.timedate1.conf $(DESTDIR)$(PREFIX)/share/dbus-1/system.d/org.freedesktop.timedate1.conf
	install -Dm644 packaging/org.freedesktop.timedate1.service $(DESTDIR)$(PREFIX)/share/dbus-1/system-services/org.freedesktop.timedate1.service
	install -Dm644 packaging/sinty-timedated.service $(DESTDIR)$(PREFIX)/lib/systemd/system/sinty-timedated.service

clean:
	rm -rf $(OUT)
