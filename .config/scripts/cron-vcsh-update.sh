#!/usr/bin/env bash
set -uo pipefail

# cron-vcsh-update.sh - pull all vcsh repos and send desktop notifications
# On a successful pull: notifies with SHA, commit message, and per-file +/- stats.
# On a merge conflict:  aborts the merge (leaving no conflict markers on disk)
#                       and notifies with the repo name and git diff output.

# Prevent concurrent runs
exec 9>/tmp/cron-vcsh-update.lock
flock --nonblock 9 || exit 0

_html_escape() { sed 's/\x1b\[[0-9;]*m//g; s/^─\+$/'"$(printf '─%.0s' {1..63})"'/; s/&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g'; }

_notify_open() {
    local summary="$1" body="$2"
    shift 2
    local files=("$@")
    (
        action=$(notify-send --action="open=Open in code" -- "$summary" "$body")
        [[ "$action" == "open" ]] && code "${files[@]}" &
    ) &
    disown 2>/dev/null || true
}

_pull_repo() {
    local repo="$1"
    local old_sha
    old_sha=$(vcsh "$repo" rev-parse HEAD 2>/dev/null) || return

    # Skip repos with staged changes — autostash (rebase.autostash=true) pops without
    # --index, which silently drops the staged/unstaged distinction on restore.
    vcsh "$repo" diff --cached --quiet 2>/dev/null || return

    if ! vcsh "$repo" pull 2>&1 >/dev/null; then
        conflict_files=$(vcsh "$repo" status --porcelain 2>/dev/null \
            | awk '$1 ~ /^(UU|AA|DD|AU|UA|DU|UD)$/ {print $2}') || true

        if [[ -n "$conflict_files" ]]; then
            while IFS= read -r f; do
                body=$'\n'"$(vcsh "$repo" diff -- "$f" 2>/dev/null | diff-so-fancy | _html_escape)"
                _notify_open "$repo — merge conflict: $f" "$body" "$f"
            done <<< "$conflict_files"

            vcsh "$repo" merge --abort 2>/dev/null || true
        fi
    else
        local new_sha
        new_sha=$(vcsh "$repo" rev-parse HEAD 2>/dev/null) || return
        [[ "$old_sha" == "$new_sha" ]] && return

        local body=""
        while IFS= read -r logline; do
            commit_sha="${logline%% *}"
            commit_msg="${logline#* }"
            [[ -n "$body" ]] && body+=$'\n'
            body+="${commit_sha} ${commit_msg}"

            numstat=$(vcsh "$repo" diff --numstat "${commit_sha}~1" "$commit_sha" 2>/dev/null) || numstat=""
            if [[ -n "$numstat" ]]; then
                while IFS=$'\t' read -r added deleted file; do
                    body+=$'\n'"+${added} -${deleted} ${file}"
                done <<< "$numstat"
            fi
        done < <(vcsh "$repo" log --reverse --format="%h %s" "${old_sha}..HEAD" 2>/dev/null)

        local commit_count
        commit_count=$(vcsh "$repo" rev-list --count "${old_sha}..HEAD" 2>/dev/null) || commit_count="?"
        notify-send -- "$repo - ${commit_count} commits" "$body"
    fi
}

_sync() {
    # Fetch remote branch OIDs in a single GitHub GraphQL request
    local repos=()
    local local_oids=()
    local query='query{repositoryOwner(login:"sabrehagen"){'
    local i=0
    while IFS= read -r repo; do
        repo_dir=$HOME/.config/vcsh/repo.d/$repo.git
        branch=$(git --git-dir $repo_dir symbolic-ref --short HEAD 2>/dev/null) || continue
        local_oid=$(git --git-dir $repo_dir rev-parse --verify refs/remotes/origin/$branch 2>/dev/null) || local_oid=''
        repos+=($repo)
        local_oids+=("$local_oid")
        query+="r$i:repository(name:\"$repo\"){ref(qualifiedName:\"refs/heads/$branch\"){target{oid}}}"
        (( ++i ))
    done < <(vcsh list)
    query+='}}'

    local stale_repos=()
    while IFS=$'\t' read -r idx remote_oid; do
        if test ${remote_oid:+x} && [ "$remote_oid" != "${local_oids[$idx]}" ]; then
            stale_repos+=(${repos[$idx]})
        fi
    done < <(gh api graphql --raw-field query="$query" --jq '.data.repositoryOwner | to_entries[] | select(.value.ref.target.oid != null) | "\(.key | ltrimstr("r"))\t\(.value.ref.target.oid)"' 2>/dev/null)

    (( ${#stale_repos[@]} == 0 )) && return 0

    # Ensure a ControlMaster is running before pulling
    ssh -O check git@github.com &>/dev/null || ssh -fNM git@github.com 2>/dev/null
    for _ in $(seq 50); do ssh -O check git@github.com &>/dev/null && break; sleep 0.1; done
    ssh -O check git@github.com &>/dev/null || return 0

    local max_jobs=5
    local running=0
    for repo in "${stale_repos[@]}"; do
        _pull_repo "$repo" &
        (( ++running >= max_jobs )) && { wait -n; ((running--)); }
    done
    wait
}

# Poll remote dotfiles repos every 5 minutes
while true; do
    _sync
    sleep 300
done
