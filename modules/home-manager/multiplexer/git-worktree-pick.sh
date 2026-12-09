# Prints "<name>\t<path>" for the chosen worktree, creating it when needed.
main=$(git worktree list --porcelain | sed -n '1s/^worktree //p')
worktrees=$(git worktree list --porcelain | awk '
  /^worktree / { path = substr($0, 10) }
  /^branch / { sub("refs/heads/", "", $2); print $2 "\t" path }
')
branches=$(git for-each-ref --format='%(refname:short)' refs/heads |
  grep -vxF -f <(cut -f1 <<<"$worktrees") || true)
remotes=$(git for-each-ref --format='%(refname:lstrip=2)' refs/remotes | grep -v '/HEAD$' || true)

choice=$(
  { printf '%s\n' "$worktrees" "$branches" "$remotes"; } |
    awk -F '\t' 'NF { print $1 "\t" $2 }' |
    fzf --print-query --delimiter='\t' --prompt='worktree> ' \
      --header='Enter opens or creates; a new name creates a branch' || true
)
query=$(sed -n 1p <<<"$choice")
selection=$(sed -n 2p <<<"$choice")
branch=${selection%%$'\t'*}
path=${selection#*$'\t'}

if [[ -z $selection ]]; then
  [[ -n $query ]] || exit 1
  branch=$query
  path=
fi

remote=
if [[ -z $path ]] && ! git show-ref --verify --quiet "refs/heads/$branch" &&
  git show-ref --verify --quiet "refs/remotes/$branch"; then
  remote=$branch
  branch=${remote#*/}
  path=$(awk -F '\t' -v b="$branch" '$1 == b { print $2; exit }' <<<"$worktrees")
fi

if [[ -z $path ]]; then
  read -e -r -i "${branch//\//-}" -p "Worktree name for $branch: " name </dev/tty
  name=${name:-$branch}
  path="$main/.worktrees/${name//\//-}"
  exclude="$(git rev-parse --path-format=absolute --git-common-dir)/info/exclude"
  if ! grep -qxF '/.worktrees/' "$exclude" 2>/dev/null; then
    mkdir -p "$(dirname "$exclude")"
    echo '/.worktrees/' >>"$exclude"
  fi

  if git show-ref --verify --quiet "refs/heads/$branch"; then
    git worktree add "$path" "$branch" >&2
  elif [[ -n $remote ]]; then
    git worktree add --track -b "$branch" "$path" "$remote" >&2
  else
    git worktree add -b "$branch" "$path" >&2
  fi
fi

if [[ $path == "$main" ]]; then
  printf '%s\t%s\n' "$branch" "$path"
else
  printf '%s\t%s\n' "$(basename "$path")" "$path"
fi
