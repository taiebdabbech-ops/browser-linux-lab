# make deps       install build tools (Ubuntu 24.04, as root)
# make            build everything into dist/
# make test       start the snapshot and run real commands in it
# make test-page  open the page in Chrome and use it
# make serve      then open http://localhost:8000
export W := $(CURDIR)/work

all: dist/machine/info.js
deps:
	bash build/00-host-deps.sh
node_modules/.ready: package.json package-lock.json
	npm ci --no-audit --no-fund && touch $@
$(W)/fetched: guest/packages.txt build/01-fetch.sh
	bash build/01-fetch.sh && touch $@
$(W)/bzImage: $(W)/fetched kernel/config.fragment build/02-kernel.sh
	bash build/02-kernel.sh
$(W)/tools/nmap: $(W)/fetched build/03-tools.sh build/blas-shim.c
	bash build/03-tools.sh
$(W)/initramfs.cpio: $(W)/tools/nmap build/04-rootfs.sh $(shell find guest -type f)
	bash build/04-rootfs.sh
$(W)/seabios.bin: build/bios.sh | $(W)/fetched
	bash build/bios.sh
$(W)/state.bin: $(W)/bzImage $(W)/initramfs.cpio $(W)/seabios.bin node_modules/.ready build/05-snapshot.mjs build/vm.mjs
	node build/05-snapshot.mjs
dist/machine/info.js: $(W)/state.bin $(shell find web -type f) build/06-site.sh THIRD-PARTY.md
	bash build/06-site.sh
test: all
	node tests/machine.mjs
test-page: all
	node tests/page.mjs
serve:
	cd dist && python3 -m http.server 8000

.PHONY: all deps test test-page serve
