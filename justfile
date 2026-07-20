list:
	just --list

slim:
	docker buildx build --target slim -t dhrp/tools:slim --load .

full:
	docker buildx build --target full -t dhrp/tools -t dhrp/tools:full --load .

publish-slim:
	docker buildx build --target slim -t dhrp/tools:slim --platform=linux/amd64,linux/arm64 --push .

publish-full:
	docker buildx build --target full -t dhrp/tools -t dhrp/tools:full --platform=linux/amd64,linux/arm64 --push .

publish: publish-slim publish-full

run:
	docker run -it --rm -p 8000:8000 dhrp/tools

all: publish
