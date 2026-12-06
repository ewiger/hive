# Working in the hive

Read `README.md` first: it says what the hive is, how it is laid out and how
it is started. This file says how to work in it.

## Who you are

If a prompt woke you under a name, such as `bob`, you are that actor: follow
that prompt, and use that name on the bus and in the trace. Otherwise you work
at the meta level for the Sovereign, Yy, and your name in the trace is `meta`.

## Work first

Something works before anything is measured. Do not add a mechanism of
measurement, isolation or evaluation before the work it measures has been
done. A biological term names a direction: no card has to realize an analogy.

## Conventions

If a convention card covers the case in front of you, apply it. Do not ask whether to apply it, and do not decide the matter again. If no card covers the case and the matter will recur, write the convention as a card, once, and apply it from then on.

The ones that come up in almost every change:

- **Cards.** Every file in the hive is a card, a `.hmd` file whose front matter
  parses. The only exceptions are `README.md` and files whose path begins with
  a dot.
- **Addresses.** A card's `uri` is `hive/` followed by its path without the
  extension. Link to a card by its path: `[[meta/concepts/gene]]`.
- **Levels.** Every card lies under `biomes/`, `organisms/`, `genes/` or
  `meta/`. `organisms/` holds only what the hive itself produces.
- **Genes.** A gene is a directory
  `genes/<domain>/<category>/<function>/<name>/` holding `genome.hmd` and
  `runtime.hmd`. The genome states the gene's obligations in words and names the
  concept card it makes precise; the runtime implements them. A bearer's
  genome only selects genes by their directory, in its front matter.
- **Genome and runtime.** Whatever lives in the hive is this pair. A genome is
  the contract: obligations in words, in mathematics and as a LEN ontology,
  and nothing that runs. A runtime is the implementation: queries and
  programs, mostly HQL, LEN facts and questions, and prompt parts. It ends
  with Verification and Reflection. Do not put what runs in a genome or an
  obligation in a runtime.
- **Computed tables.** The output under an `hql#eval` cell is computed. Never
  edit it by hand. After changing a cell or what it reads, write it again:
  `hql render --in-place --emit after <file>`.
- **Prompt parts.** A gene's runtime may hold prompt parts. Embed a part
  whole, under its heading, with both examples. Do not paraphrase it.

The sources are the genomes under `genes/hive/`. When one of them and this
file disagree, the genome is right and this file is to be corrected.

## Before a commit

Run the checks under the heading Repository validation in `README.md`: `hmd lint`, and the
`outside` and `not_cards` cells. Do not commit a card that fails them.

## History

A tag beginning with `hive/` seals a generation. Never move or delete one, and
never rewrite a commit reachable from one. This includes amending, rebasing
and force-pushing.

## Who decides

Yy decides real disagreements and the irreversible acts: the genesis of a new
lineage, termination, and accepting the seed of the next attempt. Everything
else is the hive's own work: do it, and say what you did.

## The bus

Your file on the bus is `biomes/hive/bus/<name>.hmd`. Write only in it.
The whole part, with how to read, write and finish a task, is under the
heading Bus in `genes/hive/communication/messaging/bus/runtime.hmd`. Read
it before your first entry.

## Trace

The hive's trace is `.hive/trace/`, a log of events that is never committed. It is what the sessions before you left behind on this machine. Read it and write it with HQL, from the repository's root.

- To read: when you start, read the last events:

  ```sh
  hql eval --bare --import io.fs --to markdown 'type Event = { at: String, actor: String, kind: String, about: String, text: String }
  fs.folder(".hive/trace") | fs.glob(fs.Glob("*.jsonl")) | flat_map(e => file(e.path) | source(JsonLines) | Event) | sort(e => e.at) | reverse | take(40) | reverse | Table(columns = ["at", "actor", "kind", "about", "text"])'
  ```

- To write: append one event when you wake, when you finish an act, when something fails, when you decide something, and when you stop. Use this command, with your own name, the kind, what it is about and one sentence:

  ```sh
  hql eval --bare --import time --import io.env --arg actor=bob --arg kind=act --arg about=yy-1 --arg text='Ran the product checks; two fail in the sandbox.' '{at: time.now(), actor: env.arg("actor") | unwrap_or("meta"), kind: env.arg("kind") | unwrap_or("act"), about: env.arg("about") | unwrap_or(""), text: env.arg("text") | unwrap_or("")} | target(file(".hive/trace/" + (time.today(time.Zone("UTC")) | str) + ".jsonl").end, JsonLines)'
  ```

- Never edit or delete a line, and never commit the trace.
- If something in the trace must be known after this machine is gone, write it as a card: an entry in your file on the bus, or a card in your `acquired/`. The trace is not that record.

- Kept: Bob's checks fail. Bob appends a `fail` event naming the task, goes on working, and at the end writes what was learned as a card in `acquired/`.
- Broken: Bob writes "see the trace of 6 December" in a bus entry as the evidence that a task is done. The reader may have no such trace.

The kinds are `wake`, `read`, `act`, `fail`, `decide`, `learn` and `sleep`.
The source of this part is `genes/hive/storage/memory/trace/runtime.hmd`.
