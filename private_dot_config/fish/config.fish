if status is-interactive
    # Commands to run in interactive sessions can go here
end

if test (uname) = Darwin
    fish_add_path (brew --prefix openssh)/bin
    fish_add_path (brew --prefix make)/libexec/gnubin
    fish_add_path (brew --prefix gnu-sed)/libexec/gnubin
    fish_add_path (brew --prefix jq)/bin
    fish_add_path (brew --prefix findutils)/libexec/gnubin
    fish_add_path (brew --prefix coreutils)/libexec/gnubin
    fish_add_path (brew --prefix grep)/libexec/gnubin
    fish_add_path (brew --prefix kubernetes-cli)/bin

    # assh
    alias ssh="assh wrapper ssh --"
else if test -x /home/linuxbrew/.linuxbrew/bin/brew
    /home/linuxbrew/.linuxbrew/bin/brew shellenv fish | source
    # The Mac's dev.frezbo.storm-dev-agent LaunchAgent forwards the YubiKey
    # ssh-agent here; Rex sessions are not children of an ssh login.
    set -gx SSH_AUTH_SOCK ~/.ssh/agent.sock
    # Rootless podman stands in for dockerd; DOCKER_HOST, unlike a docker
    # context, is honored by every Docker API client (talosctl, testcontainers).
    set -gx DOCKER_HOST unix:///run/user/(id -u)/podman/podman.sock
    set -gx BUILDX_BUILDER storm
    # No browser here; gh prints URLs to open on the Mac.
    set -gx GH_BROWSER echo
end
fish_add_path ~/go/bin
fish_add_path ~/.local/bin
# must stay ahead of the real claude binary; Linux brew shellenv prepends
# its bin to PATH, ahead of fish_user_paths, so move the shim explicitly.
fish_add_path --move --path ~/.local/share/claude-shim

starship init fish | source

# kubie aliases
alias kx="kubie ctx"
alias kn="kubie ns"

alias kleen="sed -i /current-context/d ~/.kube/config"

# set default EDITOR
set -x EDITOR hx

# enable letta mod muscle memory
set -x MM_REFLECT auto
# disable letta audo updater
set -x DISABLE_AUTOUPDATER 1

# direnv
direnv hook fish | source

# function to merge kubeconfig
function kmerge
    switch (count $argv)
        case 2
            if ! test -e $argv[1]
                echo "file $argv[1] does not exist"
                return 1
            end
            k8s-ctx-import -name "$argv[2]" \
                -set-current-context=false <"$argv[1]"
        case '*'
            echo "### Usage: kmerge <path to kubeconfig> <context name>"
            return 1
    end
end

# aws-vault helpers
set -x AWS_VAULT_BACKEND op-desktop
set -x AWS_VAULT_OP_VAULT_ID 4ltkousa43jjeqbg6qhwnfwsxe
set -x AWS_VAULT_OP_DESKTOP_ACCOUNT_ID Talos

function ave
    aws-vault exec --duration 12h $argv fish
end

function avl
    set -l login_url (aws-vault login --duration 12h --stdout $argv)

    set -l encoded_url (string replace -a '&' '%26' $login_url)
    set -l uri_handler "ext+container:name=Work&url=$encoded_url"
    firefox $uri_handler
end

function unmeta
    exiftool -all= -overwrite_original "$argv"
end

function qq
    clear

    set -l logpath "$TMPDIR/q"

    if test -z "$TMPDIR"
        set logpath /tmp/q
    end

    echo $logpath

    if not test -f "$logpath"
        echo 'Q LOG' >"$logpath"
    end

    tail -100f -- "$logpath"
end

alias p='pushd .'
alias g='popd'
alias d='dirs'
alias gc='git clone'
alias gs='git status'
alias gd='git diff'
alias gcm='git commit'
alias vim="hx"
alias vi="hx"

# talosctl bash completion
talosctl completion fish | source

# 1password plugins
set -gx OP_PLUGIN_ALIASES_SOURCED 1
# No op CLI on Linux; there fly authenticates with its own `fly auth login`.
if command -q op
    function fly --wraps fly
        op plugin run -- fly $argv
    end
end

# gh ff (gh alias) merges on GitHub; this wrapper then moves to the base branch,
# pulls it from the PR's own repo and drops the local head branch or worktree.
# shortcut: assumes the local branch is named like the PR head, true for wt and gh pr checkout of own branches.
function gh --wraps gh
    if test "$argv[1]" != ff
        command gh $argv
        return
    end

    set -l pr (command gh pr view $argv[2..] --json baseRefName,headRefName -q '.baseRefName, .headRefName'); or return
    set -l base $pr[1]
    set -l head $pr[2]
    command gh $argv; or return

    set -l nwo (command gh repo view --json nameWithOwner -q .nameWithOwner); or return
    set -l remote (git remote -v | string match -r '^(\S+)\s+\S*[:/]'(string escape --style=regex $nwo)'(?:\.git)? \(fetch\)$')[2]
    if test -z "$remote"
        echo "gh ff: no git remote points at $nwo, skipping local cleanup" >&2
        return 1
    end

    set -l main_tree (git worktree list --porcelain | string replace -rf '^worktree ' '')[1]
    set -l main_branch (git -C $main_tree branch --show-current)
    if test "$main_branch" != "$head"; and git worktree list --porcelain | string match -q "branch refs/heads/$head"
        wt switch $base; and git pull --ff-only $remote $base; and wt remove $head
    else
        git switch $base; and git pull --ff-only $remote $base; or return
        if git show-ref -q --verify refs/heads/$head
            git branch -d $head
        end
    end
end
