VERSION ?= 1.3.0

.PHONY: check dist clean

check:
	./scripts/check.sh

dist: check
	./scripts/build-release.sh "$(VERSION)"

clean:
	rm -rf -- dist
