VERSION ?= 1.2.0

.PHONY: check dist clean

check:
	./scripts/check.sh

dist: check
	./scripts/build-release.sh "$(VERSION)"

clean:
	rm -rf -- dist
