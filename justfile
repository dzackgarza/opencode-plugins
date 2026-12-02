set fallback := true

plugins := "plugins/opencode-memory-plugin plugins/opencode-plugin-improved-task plugins/opencode-plugin-improved-todowrite plugins/opencode-plugin-improved-webtools plugins/opencode-plugin-prompt-transformer plugins/opencode-plugin-reminder-injection plugins/opencode-zotero-plugin"

[private]
default:
	@just --list

[private]
_run-plugin-recipe recipe:
	#!/usr/bin/env bash
	set -euo pipefail
	for plugin in {{plugins}}; do
		if [[ -f "$plugin/justfile" ]]; then
			echo "Running {{recipe}} for $plugin"
			just --justfile "$plugin/justfile" --working-directory "$plugin" "{{recipe}}"
		fi
	done

[private]
sync-all-metadata:
	#!/usr/bin/env bash
	set -euo pipefail
	for plugin in {{plugins}}; do
		if [ -f "$plugin/package.json" ]; then
			echo "Syncing $plugin"
			REPO_URL=$(cd "$plugin" && git remote get-url origin | sed 's/git@github.com:/https:\/\/github.com\//')
			python3 -c "import json; d=json.load(open('$plugin/package.json')); d['repository']={'type':'git','url':'git+'+'$REPO_URL'}; json.dump(d, open('$plugin/package.json','w'), indent=2); print('', file=open('$plugin/package.json','a'))"
		fi
	done

[private]
setup-all-npm-trust:
	just --justfile "{{justfile()}}" _run-plugin-recipe setup-npm-trust

[private]
publish-all:
	just --justfile "{{justfile()}}" _run-plugin-recipe publish

[private]
test-all:
	just --justfile "{{justfile()}}" _run-plugin-recipe test

[private]
_check-dashboard:
	@bunx tsc dashboard.ts --noEmit --esModuleInterop --skipLibCheck --target esnext --lib esnext,dom

[private]
build-dashboard: _check-dashboard
	@bunx tsc dashboard.ts --outFile /home/dzack/www/html/dashboard.js --esModuleInterop --skipLibCheck --target esnext --lib esnext,dom

[private]
refresh-dashboard-token:
	@python3 -c "import subprocess; token = subprocess.check_output(['gh', 'auth', 'token'], text=True).strip(); open('/home/dzack/www/html/config.js', 'w').write(f'window.GITHUB_TOKEN = \"{token}\";\n')"

[private]
update-usage:
        #!/usr/bin/env bash
        set -euo pipefail
        source ~/.envrc 2>/dev/null || true
        uvx --from git+https://github.com/dzackgarza/usage-limits usage-limits --json > /home/dzack/www/html/usage.json


[private]
ctags dir=".":
	#!/usr/bin/env bash
	set -euo pipefail
	LOCKFILE="{{dir}}/.git/ctags.lock"
	TIMEOUT_SECONDS=60
	TAGS_FILE="{{dir}}/tags"
	flock -n -x "$LOCKFILE" timeout "$TIMEOUT_SECONDS" ctags -R \
		--extras=+r \
		--tag-relative=yes \
		--languages=JavaScript,TypeScript,Python,Rust,Go,Java,C,C++,Markdown \
		--exclude=.git \
		--exclude=node_modules \
		--exclude=vendor \
		--exclude=dist \
		--exclude=build \
		--exclude=.venv \
		--exclude=__pycache__ \
		--exclude='**/*.min.js' \
		--exclude='**/*.bundle.js' \
		--exclude='**/*.d.ts' \
		--exclude='**/shims/**' \
		-f "$TAGS_FILE" \
		"{{dir}}" >/dev/null 2>&1 || true

[private]
test-commit:
    @ai-review-ci local-check --scope staged

[private]
test-push:
    @ai-review-ci local-check --scope push
