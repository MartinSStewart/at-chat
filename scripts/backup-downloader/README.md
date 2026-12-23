# at-chat backup downloader

Downloads any **new** backups from the production server's backups folder over
SSH, then checks that the newest backup still decodes and still contains the
same old messages it did last time.

It does a single incremental sync and check per run and then exits. A **systemd
timer** (or cron) triggers it **once a day**. Keeping the program single-shot
means it survives reboots, never drifts, and can't silently die like a
long-lived process — the scheduler owns "once a day", the program owns
"download the new backups and check them".

The actual transfer is `rsync --ignore-existing` over SSH, so only backup files
that aren't already present locally are downloaded; re-running is cheap.

## How it's built

The program is [`src/Backup.elm`](src/Backup.elm), compiled by **Lamdera** and
run by [`run.js`](run.js) on Node.

It used to be an [Eco](https://eco-lang.org/) program — Elm compiled to a native
executable, with direct access to the file system and to subprocesses. Eco can't
compile Lamdera projects, and reading a backup needs the `w3_decode_*` functions
that the Lamdera compiler generates, so the program moved to `lamdera make` and
`run.js` now supplies over ports what `Eco.File`, `Eco.Process` and
`Eco.Console` used to supply directly:

| Port             | Replaces                                 |
| ---------------- | ---------------------------------------- |
| `findExecutable` | `Eco.File.findExecutable`                |
| `dirExists`      | `Eco.File.dirExists`                     |
| `createDir`      | `Eco.File.createDir`                     |
| `runProcess`     | `Eco.Process.spawn` + `Eco.Process.wait` |
| `listDir`        | *(new)* reading the backups folder       |
| `readBackupFile` | *(new)* reading a backup                 |
| `readFile`       | *(new)* reading a reference export       |
| `writeFile`      | *(new)* writing a reference export       |
| `stdout`/`stderr`| `Eco.Console.write`                      |
| `exit`           | `Eco.Process.exit`                       |

Because `Backup.elm` is compiled against the main project it lives in the root
`elm.json`'s source directories, not in its own `elm.json`.

## What it does

1. Reads its configuration from environment variables (all optional).
2. Checks that `rsync` is installed.
3. Creates the local destination directory if needed.
4. Runs:
   ```
   rsync --archive --compress --partial --ignore-existing --human-readable --stats \
     -e "ssh -o BatchMode=yes -o StrictHostKeyChecking=accept-new -o ConnectTimeout=30" \
     root@at-chat.app:/var/lib/atchat/backups/  ./at-chat-backups
   ```
5. Decodes the newest `backend-export-*.bin` with
   `WireHelper.foldStreamedBackendModel`, and as it goes takes the first five
   normal guilds and the first five Discord guilds and exports the busiest
   channel of each, plus the five longest normal DM channels and the five
   longest Discord DM channels, to JSON with `ChannelExport`, the same code
   behind the "Export channel" button. Failing to decode is itself a failure —
   it means the backup is corrupt, or that this program was built from a
   different version of at-chat than the one that wrote it.
6. Compares each export against that channel's reference export (see below).
7. Prints a summary and exits `0` on success, or non-zero on failure — so the
   systemd timer records whether the run worked.

## Memory

A backup expands to more than twenty times its file size once decoded, so
decoding one into a `BackendModel` and picking through it afterwards runs out of
memory on anything but a small backup: a 21 MB backup peaked at 3.0 GB, most of
it spent turning base64 into `Bytes`.

Two things keep that down. The file crosses the port as `Bytes` rather than
base64, which Lamdera allows and which costs nothing beyond the file itself.
And `foldStreamedBackendModel` hands over one guild or DM channel at a time, so
the picked channels' exports are all that survive.

That puts the peak in proportion to the largest single guild rather than to the
whole backup — a 21 MB backup peaks at around 280 MB and a 58 MB one spread over
20 guilds at around 500 MB. A single guild holding most of the history is still
the worst case, since a guild has to be decoded in one piece.

A DM channel is only exported once it's longer than the shortest of the five
kept so far, which keeps the wasted renders down when most DM channels are
short. The exports themselves are what's held on to, not the channels.

## Which channels get checked

The first five guilds of each kind, in the order they appear in the backup, and
within each of those the channel with the most messages. There's no guild to
pick a busiest channel out of for DMs, so instead the five longest normal DM
channels and the five longest Discord DM channels in the whole backup are
checked. Nothing is random, so a run checks the same channels the last run did
and a reference export stays comparable from one day to the next. Ties on
message count go to whichever channel comes first, so the choice only moves when
the traffic does.

## The integrity check

The first time a channel is picked there's nothing to compare against, so its
export is written to `<dest>/reference-exports/` and becomes the reference. On
later runs the fresh export is compared against that file. Two things fail a run:

**Messages older than a week changed.** Recent messages are still being edited,
reacted to and replied to, so they're expected to differ between two backups; a
message from a month ago changing means the backup lost or corrupted data. Thread
messages are dated individually rather than inheriting their parent's age, so a
new reply to an old message doesn't look like the old message changed.

**A channel with a reference export is no longer in the backup.** Every channel
in the backup is noted while it's decoded, including ones in guilds past the
first five and DM channels that aren't among the longest, so a leftover
reference export means that channel is genuinely gone. That's either a deleted
channel or a backup that lost one, and the program can't tell which — so it
reports and lets you decide.

When a channel passes, its reference is rewritten from the fresh export. Old
messages are identical either way, and it means messages that have since aged
past a week get covered from then on. When a channel fails, its reference is left
alone so the next run compares against the same known-good copy.

Both kinds of failure can also be raised by something you did on purpose:
editing or deleting a week-old message, or deleting a channel or guild. A false
alarm is cheap to clear — delete the channel's file from `reference-exports/`,
and the next run either writes a fresh reference or stops mentioning it.

## Configuration

| Environment variable     | Default                                         | Meaning                                   |
| ------------------------ | ----------------------------------------------- | ----------------------------------------- |
| `AT_CHAT_BACKUP_SOURCE`  | `root@at-chat.app:/var/lib/atchat/backups/`     | Remote rsync source (note trailing `/`).  |
| `AT_CHAT_BACKUP_DEST`    | `./at-chat-backups`                             | Local directory to download backups into. Resolved against the working directory, and printed absolute so a run always says where it put things. |
| `AT_CHAT_SSH_KEY`        | *(unset)*                                       | Path to an SSH private key to use.        |

The remote source default matches `SERVER_BACKUPS_PATH` in
`rust-server/src/main.rs` (`./var/lib/atchat/backups/`). Adjust
`AT_CHAT_BACKUP_SOURCE` if the server's working directory differs.

## Prerequisites

- Node and the repo's npm dependencies (`npm ci` in the repo root).
- `rsync` and `ssh` on the machine that runs this.
- SSH access to `root@at-chat.app` **without an interactive password** — i.e. a
  key in your ssh-agent, a key referenced by `AT_CHAT_SSH_KEY`, or an entry in
  `~/.ssh/config`. The program runs ssh with `BatchMode=yes`, so a password
  prompt is treated as a failure rather than hanging.

## Build and run

From the repo root:

```
npm run backup-downloader
```

That compiles `src/Backup.elm` to `BackupElm.js` and runs it. To build and run
separately:

```
lamdera make scripts/backup-downloader/src/Backup.elm --output scripts/backup-downloader/BackupElm.js
node scripts/backup-downloader/run.js
# or with overrides:
AT_CHAT_BACKUP_DEST=/mnt/backups node scripts/backup-downloader/run.js
```

Rebuild whenever at-chat's `Types.elm` changes, otherwise the program won't be
able to decode backups written by the deployed version.

## Schedule it once a day (systemd — recommended)

Unit files are in [`systemd/`](systemd). To install them as a **user** service
(no root needed):

```
mkdir -p ~/.config/systemd/user
cp systemd/at-chat-backup.service ~/.config/systemd/user/
cp systemd/at-chat-backup.timer   ~/.config/systemd/user/

# Edit the copied .service if your paths/config differ, then:
systemctl --user daemon-reload
systemctl --user enable --now at-chat-backup.timer

# Check it:
systemctl --user list-timers at-chat-backup.timer
journalctl --user -u at-chat-backup.service      # run logs
systemctl --user start at-chat-backup.service    # trigger a run now
```

For a system-wide install, drop the files in `/etc/systemd/system/`, replace the
`%h` paths with absolute ones plus a `User=` line, and use `systemctl` without
`--user`.

The `.service` is `Type=oneshot` and the `.timer` fires daily at 04:00 with
`Persistent=true`, so a missed run (machine off) happens at next boot.

## Schedule it once a day (cron — alternative)

```
crontab -e
```

```cron
0 4 * * * /usr/bin/node /home/USER/at-chat/scripts/backup-downloader/run.js >> /home/USER/at-chat-backup.log 2>&1
```

## Comparing two backups

`backup-diff.js` answers "this backup is smaller than the last one, what's gone?". It's
separate from the daily check above: it takes two exports and prints

1. the size of every part of the model in both, biggest loss first, adding up to the file
   sizes,
2. the guilds, Discord guilds and Slack workspaces that were removed, and for the rest, the
   channels that were removed, got smaller or lost messages,
3. the same for DM channels of all three kinds,
4. which users, files, Discord users, Discord attachments, Slack users, Slack files, stickers,
   custom emojis and deleted guilds were removed, and which got smaller or changed label (a
   Discord or Slack account that went from linked to not linked shows up there).

An export only decodes with the codecs of the version of at-chat that wrote it, so build the
tool from the commit that was deployed when both exports were taken:

```
scripts/backup-downloader/build-backup-diff.sh <deployed commit> [output path]
```

That checks the commit out into a temporary worktree, compiles `src/BackupDiff.elm` there and
writes one self-contained `backup-diff.js`, so it can be copied to wherever the backups are
and run with plain node:

```
node backup-diff.js backend-export-2026-11-13-22:14:22.bin backend-export-2026-11-14-02:13:38.bin
```

The report goes to stdout. Progress and the run's peak memory go to stderr. It decodes one
export at a time the same way the daily check does, keeping only a summary of the first, so
memory is in proportion to the non-guild part of the model plus the largest single guild
rather than to the whole backup.

## Measuring how much heap a backup takes

`backup-heap.js` answers "which part of the model fills node's memory?". The sizes `backup-diff.js`
prints are of the encoding, and a backup takes over twenty times its file size once decoded, by
different amounts for different parts. This loads one export whole, then empties its parts one at
a time, running a full garbage collection after each, and prints how much heap each part was
keeping alive. The Discord guilds are split into their links, thread messages, channel messages,
members and the rest.

```
scripts/backup-downloader/build-backup-heap.sh <deployed commit> [output path]
node --expose-gc --max-old-space-size=8000 backup-heap.js backend-export-2026-12-23-21:00:00.bin
```

It holds the whole decoded model, so it needs about as much memory as the production backend
does. Don't run it on the production server.

## Files

| File                            | Purpose                                                   |
| ------------------------------- | --------------------------------------------------------- |
| `src/Backup.elm`                | The program.                                              |
| `src/ExportComparison.elm`      | Compares a channel export against its reference export.   |
| `src/BackupDiff.elm`            | Compares two whole exports (see "Comparing two backups"). |
| `backup-diff-runner.js`         | Node host appended to the compiled `BackupDiff.elm`.      |
| `build-backup-diff.sh`          | Builds `backup-diff.js` from a given commit.              |
| `src/BackupHeap.elm`            | Measures the heap each part of an export takes.           |
| `backup-heap-runner.js`         | Node host appended to the compiled `BackupHeap.elm`.      |
| `build-backup-heap.sh`          | Builds `backup-heap.js` from a given commit.              |
| `run.js`                        | Node host that starts the program and implements its ports.|
| `systemd/at-chat-backup.service`| One-shot unit that runs the program.                      |
| `systemd/at-chat-backup.timer`  | Daily trigger for the service.                            |
