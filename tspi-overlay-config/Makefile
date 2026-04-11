BINARY    = tspi-overlay-config
INSTALL   = ../binary/usr/local/bin
GOFLAGS   = CGO_ENABLED=0
LDFLAGS   = -s -w
VERSION   = 2.0.0

# default: cross-compile for arm64
.PHONY: build install clean build-host

build:
	GOOS=linux GOARCH=arm64 $(GOFLAGS) go build -ldflags="$(LDFLAGS)" -o $(BINARY) .

# native build (for testing)
build-host:
	$(GOFLAGS) go build -ldflags="$(LDFLAGS)" -o $(BINARY) .

install: build
	install -D -m 755 $(BINARY) $(INSTALL)/$(BINARY)

clean:
	rm -f $(BINARY)
