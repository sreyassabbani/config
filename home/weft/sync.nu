# weft-sync: commits and pushes the vault, as obsidian-git did, and writes
# daily change lists, as obsidian-list-modified did. home/weft.nix sets
# WEFT_VAULT (the vault) and WEFT_LISTED (the file holding the last day whose
# lists are written) and runs it from launchd; `weft sync` runs it by hand,
# and so can Hibi.
#
#   weft-sync        write lists, commit, push; pull only if the push is
#                    rejected (Helix does not reload files changed on disk,
#                    so pulling under an open note is avoided, not handled)
#   weft-sync due    the same, if a backup is due; launchd's mode
#   weft-sync login  the same, pulling first
#
# Lists are written for finished days only, so today's appear tomorrow and
# the note being written in is never touched.
#
# It follows Hibi's backup contract (hibi/docs/backups-plan.md), so the two
# never run at once and Hibi can show the countdown and the result. In the
# vault's git folder, hibi-backup.lock is held for a whole run, and
# hibi-backup.json says how the last one went and when the next is due,
# every 30 minutes. A backup is due once that time has come, so any run
# restarts the period. Also from the contract:
#
#   HIBI_BACKUP_MESSAGE    the commit's subject, instead of the usual one
#   HIBI_BACKUP_DELETIONS  how many deleted files a person agreed to
#
# Over 20 deleted files that are also over a quarter of the vault hold a
# scheduled run; `weft sync` goes ahead. Files over 100 MB and new files that
# look like passwords or private keys are left out, and the log names them.
# A conflicting pull changes nothing. A problem is notified once, until a
# run succeeds or a different one turns up.

const INTERVAL = 1800
# GitHub refuses larger files.
const MAX_FILE = 104857600

def stamp [] {
  date now | format date "%Y-%m-%d %H:%M:%S"
}

def seconds [] {
  date now | format date "%s" | into int
}

# Runs git, returning its output and failing with what it said.
def --wrapped git-out [...args] {
  let r = $in | ^git ...$args | complete
  if $r.exit_code != 0 {
    error make --unspanned {msg: ($r.stderr | str trim)}
  }
  $r.stdout
}

def nul-list [] {
  split row (char nul) | where $it != ""
}

# Problems

def notify [message: string] {
  try {
    ^/usr/bin/osascript -e 'on run argv' -e 'display notification (item 1 of argv) with title "weft-sync"' -e 'end run' $message
  }
}

def problem-file [] {
  $env.WEFT_LISTED | path dirname | path join "problem"
}

# Notifies if this problem is not the one last notified. True if it was new.
def new-problem [key: string, message: string] {
  let file = problem-file
  if ($file | path exists) and (open --raw $file) == $key { return false }
  notify $message
  try {
    mkdir ($file | path dirname)
    $key | save --force --raw $file
  }
  true
}

# Stops before there is a lock to take or a status to write.
def broken [mode: string, message: string] {
  # Woken every minute, so the log gets it once too.
  if (new-problem $"setup ($message)" $message) or $mode == "sync" {
    print --stderr $"weft-sync: ($message)"
  }
  exit 1
}

# The contract's files

# A JSON object from a small regular file, or null.
def read-json [file: string] {
  try {
    let file = $file | path expand
    if ($file | path type) != "file" or (ls --directory $file | get 0.size) > 64KiB { return null }
    let value = open --raw $file | decode utf-8 | from json --strict
    if ($value | describe) starts-with "record" { $value }
  } catch { null }
}

def whole [value: any] {
  if ($value | describe) == "int" and $value >= 0 { $value }
}

# Whether `next` has come, was never written, or is so far off that the
# clock must have jumped back.
def is-due [git_dir: string] {
  let s = read-json ($git_dir | path join "hibi-backup.json")
  if $s == null or (whole $s.version? | default 0) < 1 or ($s.by? | describe) != "string" or $s.by == "" {
    return true
  }
  let next = whole $s.next?
  if $next == null or $next > 100_000_000_000 { return true }
  let given = whole $s.interval? | default 0
  let interval = if $given == 0 { $INTERVAL } else { [([$given 60] | math max) 604800] | math min }
  let now = seconds
  $now >= $next or $next - $now > 2 * $interval
}

def write-status [git_dir: string, started: int, outcome: record] {
  let finished = seconds
  let message = $outcome.message | str replace --all --regex '\p{Cc}' " " | split chars | first 200 | str join
  let status = {
    version: 1
    by: "weft-sync"
    interval: $INTERVAL
    started: $started
    finished: $finished
    next: ($finished + $INTERVAL)
    result: $outcome.result
    message: $message
  }
  let status = if $outcome.reason? == null { $status } else { $status | insert reason $outcome.reason }
  let temp = $git_dir | path join $".hibi-backup.json.($nu.pid)-0.tmp"
  ($status | to json --raw) + "\n" | save --force --raw $temp
  ^/bin/mv -f $temp ($git_dir | path join "hibi-backup.json")
}

# The lock is a folder holding an `owner` file, as Hibi's lock.rs makes it.

def file-age [path: string] {
  let r = ^/usr/bin/stat -f "%m" $path | complete
  if $r.exit_code == 0 { (seconds) - ($r.stdout | str trim | into int) }
}

def inode [path: string] {
  ^/usr/bin/stat -f "%i" $path | complete | get stdout | str trim
}

def lock-owner [dir: string] {
  read-json ($dir | path join "owner") | default {}
}

# Signal 0 only asks whether the process exists; another user's one refuses it.
def alive [pid: int] {
  if $pid <= 0 or $pid > 2147483647 { return false }
  let r = ^/bin/kill -0 $pid | complete
  $r.exit_code == 0 or $r.stderr =~ "not permitted"
}

# Its process is gone, or it is over ten minutes old; with no readable
# owner, it has sat for 30 seconds.
def stale [dir: string] {
  let owner = lock-owner $dir
  let pid = whole $owner.pid?
  let started = whole $owner.started?
  if $pid == null or $started == null {
    (file-age $dir | default 0) > 30
  } else {
    not (alive $pid) or ((seconds) - $started | math abs) > 600
  }
}

# Moves a lock aside and deletes it there, so nobody finds it half deleted.
def remove-lock [dir: string] {
  let aside = ($dir | str replace --regex '\.lock$' "") + $".old-($nu.pid)-(random int 0..999999)"
  if (^/bin/mv $dir $aside | complete).exit_code != 0 { return false }
  ^/bin/rm -rf $aside | complete
  true
}

# Only whoever makes `breaking` inside a stale lock may remove it, after
# looking again that it is the same stale one.
def break-stale [dir: string, judged: string] {
  let breaking = $dir | path join "breaking"
  # One left by a breaker that died.
  if (file-age $breaking | default 0) > 30 { ^/bin/rmdir $breaking | complete }
  if (^/bin/mkdir $breaking | complete).exit_code != 0 {
    # The lock vanished, so try to take it.
    return (not ($dir | path exists))
  }
  let owned = (whole (lock-owner $dir).pid?) != null
  if (inode $dir) == $judged and (not $owned or (stale $dir)) {
    return (remove-lock $dir)
  }
  ^/bin/rmdir $breaking | complete
  false
}

# The token to release the lock with, or null if someone else holds it.
def acquire [git_dir: string] {
  let dir = $git_dir | path join "hibi-backup.lock"
  for _ in 1..3 {
    let made = ^/bin/mkdir $dir | complete
    if $made.exit_code == 0 {
      let token = $"($nu.pid)-(random int 0..999999)"
      let temp = $dir | path join $".owner.($nu.pid)-0.tmp"
      try {
        {pid: $nu.pid, started: (seconds), token: $token} | to json --raw | save --raw $temp
        ^/bin/mv -f $temp ($dir | path join "owner")
        return $token
      } catch {|e|
        # Unless it was taken for a stale one before it had an owner.
        if ($dir | path exists) { error make --unspanned {msg: $e.msg} }
      }
    } else if ($dir | path exists) {
      let judged = inode $dir
      if not (stale $dir) or not (break-stale $dir $judged) { return null }
    } else if ($made.stderr !~ "File exists") {
      error make --unspanned {msg: ($made.stderr | str trim)}
    }
  }
  null
}

def wait-for-lock [git_dir: string, patience: duration] {
  let deadline = (date now) + $patience
  loop {
    let token = acquire $git_dir
    if $token != null or (date now) >= $deadline { return $token }
    sleep 200ms
  }
}

# Not ours if it was broken for being too old and taken again.
def release [git_dir: string, token: string] {
  let dir = $git_dir | path join "hibi-backup.lock"
  if (lock-owner $dir).token? == $token { remove-lock $dir | ignore }
}

# A run

# Why the repository can't be backed up right now, or null.
def blocker [git_dir: string] {
  let under_way = [
    [file reason what];
    ["MERGE_HEAD" "merge" "a merge"]
    ["rebase-merge" "rebase" "a rebase"]
    ["rebase-apply" "rebase" "a rebase"]
    ["CHERRY_PICK_HEAD" "cherry-pick" "a cherry-pick"]
    ["REVERT_HEAD" "revert" "a revert"]
    ["sequencer" "cherry-pick" "a cherry-pick"]
    ["BISECT_LOG" "bisect" "a bisect"]
  ] | where {|it| $git_dir | path join $it.file | path exists }
  let stop = {|reason, message| {result: "failed", reason: $reason, message: $message} }
  if ($under_way | is-not-empty) {
    let it = $under_way | first
    return (do $stop $it.reason $"the vault is in the middle of ($it.what); finish it, then sync resumes")
  }
  # Hibi was killed while writing files; only Hibi knows how to repair that.
  if ($git_dir | path join "hibi-backup.merge" | path exists) {
    return (do $stop "interrupted" "Hibi was stopped while merging; back up once with Hibi itself")
  }
  if (^git symbolic-ref -q HEAD | complete).exit_code == 1 {
    return (do $stop "detached" "no branch is checked out in the vault")
  }
  let lock = $git_dir | path join "index.lock"
  for _ in 1..50 {
    if not ($lock | path exists) { break }
    sleep 100ms
  }
  if ($lock | path exists) {
    return (do $stop "index-locked" "git is locked; if no git is running, delete .git/index.lock")
  }
  if (git-out ls-files -u -z) != "" {
    return (do $stop "conflicted" "the vault has conflicted files")
  }
  null
}

# Appends each finished day's change lists to that day's note, from the day
# after the last one written up to yesterday. A note that already has lists
# is left alone.
def write-lists [] {
  let listed = $env.WEFT_LISTED
  let today = date now | format date "%F"
  # The first run starts from today: earlier days are list-modified's.
  if not ($listed | path exists) {
    mkdir ($listed | path dirname)
    (date now) - 1day | format date "%F" | save $listed
    return
  }
  mut day = (open --raw $listed | str trim | into datetime) + 1day | format date "%F"
  while $day < $today {
    let next = ($day | into datetime) + 1day | format date "%F"
    let note = ($day | str replace --all "-" "/") + ".md"
    let has_lists = ($note | path exists) and (open --raw $note | str contains "%% LIST CREATED %%")
    if not $has_lists {
      let lists = (
        ^weft changes $"($day) 00:00" $"($next) 00:00" --into $note
          --exclude "[0-9][0-9][0-9][0-9]/[0-9][0-9]/[0-9][0-9].md"
      )
      if $lists != "" {
        mkdir ($note | path dirname)
        let before = if ($note | path exists) { open --raw $note } else { "" }
        let gap = if $before == "" { "" } else if ($before | str ends-with "\n") { "\n" } else { "\n\n" }
        $gap + ($lists | str trim --right) + "\n" | save --append $note
        print $"wrote change lists into ($note)"
      }
    }
    $day | save --force $listed
    $day = $next
  }
}

# Whether a file is named like a password or private key.
def secret-name [path: string] {
  let name = $path | path basename | str downcase
  let example = $name =~ '\.(example|sample|template|dist)$'
  if ($name == ".env" or ($name | str starts-with ".env.") or ($name | str ends-with ".env")) and not $example {
    return true
  }
  $name in ["id_rsa" "id_dsa" "id_ecdsa" "id_ed25519" ".netrc" ".pgpass" ".git-credentials"] or $name =~ '\.(p12|pfx|keystore|jks)$'
}

# Whether a file starts like a private key. A note may quote one further
# down, so only its first line says.
def secret-content [path: string, file: string] {
  let name = $path | path basename | str downcase
  let note = $name =~ '\.(md|markdown|txt|typ|tex|adoc|asciidoc|creole|dj|djot|mediawiki|wiki|org|rst|textile)$'
  let test = if $note {
    'export LC_ALL=C; /usr/bin/head -c 4096 "$1" | /usr/bin/sed "1s/^$(printf "\357\273\277")//" | /usr/bin/grep -a -m1 "[^[:space:]]" | /usr/bin/grep -aq "^[[:space:]]*-----BEGIN .*PRIVATE KEY"'
  } else {
    'export LC_ALL=C; /usr/bin/head -c 4096 "$1" | /usr/bin/grep -aq "^-----BEGIN .*PRIVATE KEY"'
  }
  (^/bin/sh -c $test sh $file | complete).exit_code == 0
}

# Changed files that stay out of the backup, by path from the repository's
# top, with why. Nothing is untracked or deleted.
def left-out [top: string] {
  let changed = (
    git-out status --porcelain=v2 -z --untracked-files=all --no-renames | nul-list
    | each {|record|
      let part = $record | split row " "
      if $part.0 == "?" {
        {path: ($record | str substring 2..), new: true}
      } else if $part.0 == "1" and not ($part.2 | str starts-with "S") {
        {path: ($part | skip 8 | str join " "), new: ($part.3 == "000000")}
      }
    }
  )
  mut held = []
  mut missing = []
  # A path is listed twice when it left the index but not the folder.
  for group in ($changed | group-by path | values) {
    let path = $group.0.path
    let new = $group | all {|it| $it.new }
    let file = $top | path join $path
    let stat = ^/usr/bin/stat -f "%HT/%z" $file | complete
    if $stat.exit_code != 0 {
      $missing = $missing | append $path
      continue
    }
    let stat = $stat.stdout | str trim | split row "/"
    # A folder has taken its place.
    if $stat.0 == "Directory" { continue }
    # Half of one of Hibi's saves.
    if $new and ($path | path basename) =~ '^\..*\.[0-9]+-[0-9]+\.tmp$' {
      $held = $held | append {path: $path, why: "a temporary file", new: false}
      continue
    }
    let regular = $stat.0 == "Regular File"
    if $regular and ($stat.1 | into int) > $MAX_FILE and (git-out check-attr -z filter -- $file | nul-list | get 2) != "lfs" {
      $held = $held | append {path: $path, why: "too large", new: $new}
    } else if $new and ((secret-name $path) or ($regular and (secret-content $path $file))) {
      $held = $held | append {path: $path, why: "looks like a secret", new: $new}
    }
  }
  # A file that only moved was backed up already, so it goes on being.
  let held = $held
  let gone = $missing
  if ($gone | is-empty) or not ($held | any {|it| $it.new }) { return $held }
  let known = (
    git-out ls-tree -r -z HEAD | nul-list
    | each {|record|
      let field = $record | split row "\t"
      if ($field | skip 1 | str join "\t") in $gone { $field.0 | split row " " | get 2 }
    }
  )
  $held | where {|it| not ($it.new and (git-out hash-object -- ($top | path join $it.path) | str trim) in $known) }
}

def pathspecs [magic: string, paths: list<string>] {
  $paths | each {|p| $":\(($magic))($p)" } | str join (char nul)
}

# Stages everything but the files left out.
def stage [skipped: list<string>] {
  let specs = if ($skipped | is-empty) { ":/" } else { ":/" + (char nul) + (pathspecs "top,exclude,literal" $skipped) }
  $specs | git-out add -A --pathspec-from-file=- --pathspec-file-nul
  # Someone else may have staged one.
  if ($skipped | is-not-empty) {
    pathspecs "top,literal" $skipped | git-out reset -q --pathspec-from-file=- --pathspec-file-nul
  }
}

# How many files this run would delete, if that is enough to hold it, else 0.
# Staged into a copy of the index, so a held run leaves the real one alone. A
# moved file is not deleted, which git's rename detection tells.
def mass-deletion [git_dir: string, skipped: list<string>] {
  if (^git rev-parse -q --verify HEAD | complete).exit_code != 0 { return 0 }
  let missing = git-out diff --name-only --no-renames --diff-filter=D -z HEAD | nul-list
  if ($missing | length) <= 20 { return 0 }
  let copy = $git_dir | path join "weft-sync.index"
  ^/bin/rm -f $copy $"($copy).lock"
  ^/bin/cp -p (git-out rev-parse --git-path index | str trim) $copy
  let gone = with-env {GIT_INDEX_FILE: $copy} {
    stage $skipped
    git-out diff --cached --find-renames -l0 --diff-filter=D --name-only --no-ext-diff --no-textconv -z HEAD | nul-list | length
  }
  ^/bin/rm -f $copy
  let tracked = git-out ls-tree -r --name-only -z HEAD | nul-list | length
  if $gone > 20 and $gone * 4 > $tracked { $gone } else { 0 }
}

# Commits what changed. Returns why it couldn't, or whether it did.
def commit [skipped: list<string>] {
  stage $skipped
  let files = git-out diff --cached --name-only -z | nul-list
  if ($files | is-empty) { return {committed: false} }
  let given = $env.HIBI_BACKUP_MESSAGE? | default "" | str trim --right
  let subject = if ($given | str trim) == "" { $"vault backup: (stamp)" } else { $given }
  let body = "Affected files:\n" + ($files | str join "\n")
  let r = $"($subject)\n\n($body)\n" | ^git commit -q --cleanup=whitespace -F - | complete
  if $r.exit_code != 0 {
    let said = $r.stdout + $r.stderr | str trim
    print --stderr $said
    let reason = if $said =~ "failed to sign|failed to write commit object" { "signing" } else { "commit" }
    return {result: "failed", reason: $reason, message: $"commit failed: ($said)"}
  }
  print $"committed: (git-out log -1 --format=%h | str trim)"
  {committed: true}
}

# Why the remote couldn't be used, from what git and ssh said.
def why-remote [said: string] {
  let said = $said | str downcase
  if $said =~ 'authentication failed|permission denied \(|could not read (username|password)|terminal prompts disabled|host key verification failed|passphrase|returned error: 40[13]' {
    "sign-in"
  } else if $said =~ "could not resolve|connection refused|connection timed out|operation timed out|network is unreachable|no route to host|failed to connect|connection closed|connection reset" {
    "offline"
  } else if $said =~ "does not appear to be a git repository|repository not found|' not found" {
    "missing"
  } else if $said =~ "read-only|unpack failed|remote rejected|permission denied" {
    "rejected"
  } else {
    "other"
  }
}

def not-pushed [reason: string, said: string] {
  if $said != "" { print --stderr $said }
  {result: "not-pushed", reason: $reason, message: $"push failed: ($reason)"}
}

# Runs a git command that talks to the remote or merges, with messages that
# can be read. A connection that stalls is given up within a minute, well before
# the lock could be taken for a stale one.
def --wrapped git-english [...args] {
  let ssh = $env.GIT_SSH_COMMAND? | default "ssh"
  with-env {
    LC_MESSAGES: "C"
    LANGUAGE: "C"
    LC_ALL: ""
    GIT_SSH_COMMAND: $"($ssh) -o ConnectTimeout=20 -o ServerAliveInterval=15 -o ServerAliveCountMax=3"
  } { ^git ...$args | complete }
}

# Brings in the remote's commits. Returns why it couldn't, or null. A conflict
# changes nothing: it is looked for before merging, and a merge that fails
# anyway is aborted.
def pull [git_dir: string] {
  let fetched = git-english fetch -q
  if $fetched.exit_code != 0 { return (not-pushed (why-remote $fetched.stderr) ($fetched.stderr | str trim)) }
  let found = ^git rev-parse -q --verify "@{upstream}" | complete
  # An empty remote has nothing to pull.
  if $found.exit_code != 0 { return null }
  let theirs = $found.stdout | str trim
  if (^git merge-base --is-ancestor $theirs HEAD | complete).exit_code == 0 { return null }
  let conflict = {|files| {result: "conflict", message: $"pull did not merge cleanly, so nothing was merged; merge by hand: ($files | str join ', ')"} }
  let tried = ^git merge-tree --write-tree --name-only --no-messages -z HEAD $theirs | complete
  if $tried.exit_code == 1 { return (do $conflict ($tried.stdout | nul-list | skip 1)) }

  let merge_head = $git_dir | path join "MERGE_HEAD"
  if ($merge_head | path exists) {
    return {result: "failed", reason: "merge", message: "the vault is in the middle of a merge"}
  }
  let r = git-english merge -q --ff --no-edit --no-autostash "@{upstream}"
  if $r.exit_code == 0 {
    print "pulled"
    return null
  }
  let said = $r.stdout + $r.stderr | str trim
  print --stderr $said
  # Only a merge this run started is aborted.
  let ours = ($merge_head | path exists) and (open --raw $merge_head | str trim) == $theirs and $said !~ "MERGE_HEAD exists|not concluded"
  if $ours {
    let files = git-out diff --name-only --diff-filter=U -z | nul-list
    git-out merge --abort
    if ($files | is-not-empty) { return (do $conflict $files) }
    let reason = if $said =~ "failed to sign|failed to write commit object" { "signing" } else { "commit" }
    return {result: "failed", reason: $reason, message: $"the merge could not be committed: ($said)"}
  }
  if $said =~ "would be overwritten|not uptodate" { return (not-pushed "local-changes" "") }
  not-pushed "other" ""
}

def unpushed [] {
  let r = ^git rev-list --count "@{upstream}..HEAD" -- | complete
  if $r.exit_code == 0 { return ($r.stdout | str trim | into int) }
  let all = ^git rev-list --count HEAD -- | complete
  if $all.exit_code == 0 { $all.stdout | str trim | into int } else { 0 }
}

# Pushes, pulling first at login, or when the remote has moved.
def send [mode: string, git_dir: string, committed: bool] {
  let nothing = {result: "nothing", message: "Nothing to back up"}
  let branch = git-out symbolic-ref --short HEAD | str trim
  let upstream = ["remote" "merge"] | all {|key| (^git config $"branch.($branch).($key)" | complete).exit_code == 0 }
  if not $upstream {
    return (if $committed { {result: "ok", message: "Saved on this Mac only"} } else { $nothing })
  }
  if $mode == "login" {
    let failed = pull $git_dir
    if $failed != null {
      # Offline at login with nothing waiting is no problem yet.
      if $failed.result == "not-pushed" and (unpushed) == 0 { return ($nothing | insert quiet true) }
      return $failed
    }
  }
  if (unpushed) == 0 {
    print "nothing to push"
    return $nothing
  }
  mut r = git-english push -q
  if $r.exit_code != 0 {
    if $r.stderr !~ '\(fetch first\)|\(non-fast-forward\)|\[rejected\]' {
      return (not-pushed (why-remote $r.stderr) ($r.stderr | str trim))
    }
    let failed = pull $git_dir
    if $failed != null { return $failed }
    $r = git-english push -q
    if $r.exit_code != 0 { return (not-pushed "rejected" ($r.stderr | str trim)) }
  }
  print "pushed"
  {result: "ok", message: "Pushed"}
}

def backup [mode: string, git_dir: string] {
  let stopped = blocker $git_dir
  if $stopped != null { return $stopped }
  write-lists

  let top = git-out rev-parse --show-toplevel | str trim
  let held = left-out $top
  for it in $held { print $"left out, ($it.why): ($it.path)" }
  let skipped = $held | get --optional path | default []

  let gone = mass-deletion $git_dir $skipped
  let agreed = try { $env.HIBI_BACKUP_DELETIONS? | into int } catch { null }
  # By hand means yes, unless it says how many were agreed to.
  let refused = if $mode == "sync" { $agreed != null and $gone > $agreed } else { $gone > ($agreed | default 0) }
  if $gone > 0 and $refused {
    return {result: "failed", reason: "held", message: $"($gone) files are gone, so nothing was backed up"}
  }

  let made = commit $skipped
  if $made.result? != null { return $made }
  send $mode $git_dir $made.committed
}

def main [mode: string = "sync"] {
  if $mode not-in ["sync" "due" "login"] {
    print --stderr "usage: weft-sync [due|login]"
    exit 2
  }
  let git_dir = try {
    cd $env.WEFT_VAULT
    git-out rev-parse --absolute-git-dir | str trim
  } catch {|e| broken $mode $"can't open the vault: ($e.msg)" }
  cd $env.WEFT_VAULT
  if $mode == "due" and not (is-due $git_dir) { return }

  # A scheduled run leaves it for the next minute; the others wait a while.
  let patience = if $mode == "due" { 0sec } else { 30sec }
  let token = try { wait-for-lock $git_dir $patience } catch {|e| broken $mode $"can't lock the vault: ($e.msg)" }
  if $token == null {
    if $mode != "sync" { return }
    print --stderr "weft-sync: another backup is running; try again in a moment"
    exit 1
  }

  # Another run may have finished while we took the lock.
  if $mode == "due" and not (is-due $git_dir) {
    release $git_dir $token
    return
  }
  let started = seconds
  print $"--- (stamp) ($mode)"
  let outcome = try {
    backup $mode $git_dir
  } catch {|e|
    {result: "failed", reason: "other", message: $e.msg}
  }
  try { write-status $git_dir $started $outcome } catch {|e| print --stderr $"weft-sync: can't write the status: ($e.msg)" }
  release $git_dir $token

  if $outcome.result in ["ok" "nothing"] {
    if $outcome.quiet? != true { ^/bin/rm -f (problem-file) }
    return
  }
  print --stderr $"weft-sync: ($outcome.message)"
  let hint = if $outcome.reason? == "held" { ". `weft sync` backs them up anyway" } else { "" }
  new-problem $"($outcome.result) ($outcome.reason?)" ($outcome.message + $hint) | ignore
  exit 1
}
