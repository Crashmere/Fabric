.PHONY: web build linux
web:
	cd web && npm run build
build: web
	go build -trimpath -o bin/fabric ./cmd/fabric
linux: web
	CGO_ENABLED=0 GOOS=linux GOARCH=amd64 go build -trimpath -ldflags='-s -w' -o bin/fabric-linux-amd64 ./cmd/fabric

DEPLOY := bash $(HOME)/agent-config/skills/server-operations/scripts/deploy.sh
.PHONY: deploy rollback portal nginx
deploy:
	$(DEPLOY) deploy
rollback:
	$(DEPLOY) rollback
portal:
	$(DEPLOY) portal
nginx:
	$(DEPLOY) nginx
