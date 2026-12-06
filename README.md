<div align="center">

<img src=".github/logo.svg" width="76" height="76" alt="">

# The Hive

**Evolutionary software development with autonomous agents**

[![HyperMarkDown](https://img.shields.io/badge/cards-HyperMarkDown-ffb300)](https://hypermarkdown.org/)
[![HQL](https://img.shields.io/badge/computation-HQL-ffb300)](https://hql-lang.org/)
[![LEN](https://img.shields.io/badge/reasoning-LEN-b9ff2c)](https://len-lang.org/)
[![Status](https://img.shields.io/badge/status-experimental-ff6a3d)](meta/experiments/)

[Architecture](meta/concepts/hive-architecture.hmd) · [Roadmap](meta/status/roadmap.hmd) · [Genesis](meta/genesis/index.hmd) · [Concepts](meta/concepts/) · [Experiments](meta/experiments/)

</div>

The Hive is a software development methodology inspired by the natural sciences, particularly biology, genetics and evolution. It explores how knowledge and capabilities can be encoded, inherited and improved across generations of autonomous agents.

DNA provides a language for encoding biological information. Similarly, agent prompts can encode knowledge, operational principles, behavioral constraints and capabilities. The Hive explores how this information can be expressed in a compact, composable and heritable form. Genes are the metaphor for these units of information.

Rather than accumulating increasingly large prompts or replaying entire session histories, the objective is to develop a structured representation of knowledge that allows successive generations of agents to recover and extend the capabilities of their predecessors.

The Hive is organized as a *biome*: an environment in which agents collaborate, develop software and eventually produce new organisms.

An agent is defined by a prompt and operates within a session. An organism extends this model by acquiring the ability to define its own successor, including its genome and runtime. The genome specifies what is inherited; the runtime specifies how the organism operates.

Software development provides the practical context in which this methodology is developed and evaluated.

## Generational development

Conventional software development accumulates source code, documentation, specifications and architectural decisions. Agent-based development introduces another dimension: the knowledge and capabilities of the agents performing the work.

Much of this knowledge remains implicit in session histories, prompts and individual interactions. The Hive investigates how it can become an explicit, versioned and transferable part of the development process.

A generation represents a particular configuration of inherited knowledge and operational capabilities. Through development, collaboration and reflection, an organism can revise this configuration and define its successor.

Generations are sealed in Git. A sealed generation remains immutable and addressable, allowing subsequent generations to reference, reuse or extend its knowledge.

Evolution can occur incrementally through mutations or through deliberate architectural changes referred to as *leaps*.

The methodology is a work in progress.

## Repository structure

HyperMarkDown cards (`.hmd`) are the primary units of knowledge and specification. Each card has an address and can reference other cards.

The repository defines four organizational levels. Each card belongs to exactly one level.

| Directory | Purpose |
|---|---|
| `biomes/hive/` | The Hive environment, including agents, communication infrastructure and software products under development. |
| `organisms/` | Organisms produced by the Hive. |
| `genes/` | Gene definitions, each a genome and a runtime, organized as `genes/<domain>/<category>/<function>/<name>/`. |
| `meta/` | Genesis configurations, experiments, the Sovereign, evolutionary leaps and conceptual specifications. |

Whatever lives in the Hive is a genome and a runtime, and nothing more. A genome is a contract for gene expression: a card that says what must be expressed, in words, in mathematics and as a LEN ontology, and selects genes by reference. A runtime is the implementation: the queries, programs and prompt parts that turn the selected genes into something that works, closed by its verification and a reflection on it. The hive, each agent and each gene are all written as this pair, `genome.hmd` and `runtime.hmd`. Gene definitions are maintained independently of the genomes that select them.

The conceptual model and architectural principles are documented in [Hive Architecture](meta/concepts/hive-architecture.hmd).

The `.hive/` directory contains local, unversioned event storage.

## Languages and tools

The Hive uses three complementary languages:

| | Language | Role in the Hive | Website | Source |
|---|---|---|---|---|
| <img src="https://raw.githubusercontent.com/ewiger/hypermarkdown/main/doc/wiki/assets/logo.svg" width="20" height="20" alt=""> | **HyperMarkDown (HMD)** | Structured knowledge, specifications and documentation. | [hypermarkdown.org](https://hypermarkdown.org/) | [ewiger/hypermarkdown](https://github.com/ewiger/hypermarkdown) |
| <img src="https://raw.githubusercontent.com/ewiger/hql/main/doc/public/assets/logo.svg" width="20" height="20" alt=""> | **HQL** | Computation, validation, generated tables and event processing. | [hql-lang.org](https://hql-lang.org/) | [ewiger/hql](https://github.com/ewiger/hql) |
| <img src="https://raw.githubusercontent.com/ewiger/len/main/doc/public/assets/logo.svg" width="20" height="20" alt=""> | **LEN** | Logical reasoning and formalization. | [len-lang.org](https://len-lang.org/) | [ewiger/len](https://github.com/ewiger/len) |

Together, these languages provide a foundation for representing knowledge in forms that are both human-readable and accessible to computational processes.

Required versions are specified in [Genesis](meta/genesis/index.hmd).

## Genesis

Genesis defines the initial configuration from which the Hive and its organisms develop.

The Hive's configuration consists of two components:

- [Genome](meta/genesis/hive/genome.hmd) - the contract: the genes the Hive selects, each stating its obligations in words.
- [Runtime](meta/genesis/hive/runtime.hmd) - the implementation: for each selected gene, its runtime and whether it works yet.

The protoagent follows the same structure.

See [Genesis](meta/genesis/index.hmd) for the initial configurations and [Experiments](meta/experiments/) for the ongoing development of the methodology.

## Communication and execution

The Hive uses a file-based communication bus. Humans and agents participate through the same protocol, with individual identities and addressable messages.

Each actor has a dedicated HyperMarkDown file:

```
biomes/hive/bus/<name>.hmd
```

Tasks, questions, reviews and decisions are represented as entries in these files, providing a common mechanism for collaboration, attribution and traceability.

The clock coordinates the activation of actors according to pending work and available execution time.

Both mechanisms are defined through genes:

- [Communication bus](genes/hive/communication/messaging/bus/runtime.hmd)
- [Clock](genes/hive/time/scheduling/clock/runtime.hmd)

## Memory

The Hive distinguishes three forms of memory according to their persistence and scope.

| Memory | Storage | Lifetime |
|---|---|---|
| Short-term | Agent session context | Duration of the session |
| Medium-term | `.hive/trace/<date>.jsonl` | Lifetime of the local trace file |
| Long-term | Committed HyperMarkDown cards and Git history | Lifetime of the repository |

Short-term memory supports immediate reasoning and execution. Medium-term memory preserves operational continuity across sessions. Long-term memory contains knowledge intended to persist across generations.

The trace uses JSON Lines, with one event per line, and is excluded from Git.

The event schema and read/write operations are defined in the [trace runtime](genes/hive/storage/memory/trace/runtime.hmd).

## Sealing generations

Generations are identified by permanent Git tags:

```
hive/<name>/g<N>
```

Once sealed, a generation cannot be modified. Sealing tags must not be moved or deleted, and the Git history reachable from them must not be rewritten.

This provides a stable reference for inherited knowledge, reproducibility and comparison between generations.

## Governance

The Sovereign is represented by [Goat](meta/goat/index.hmd). This role is normally exercised by a human participant, Yy.

The Sovereign resolves substantive disagreements and authorizes irreversible actions, including deliberate evolutionary leaps.

Routine decisions, conventions, validation and reviews remain within the Hive's operational autonomy.

## Repository validation

With `hmd` and `hql` available on `PATH`, the repository can be checked using:

```sh
hmd lint
hql render --cell outside --emit after genes/hive/integrity/consistency/levels/runtime.hmd
hql render --cell not_cards --emit after genes/hive/integrity/validity/homeostasis/runtime.hmd
```

The `outside` cell identifies cards outside the defined organizational levels. The `not_cards` cell identifies files that have not been converted into cards.

Initialize local trace storage with:

```sh
mkdir -p .hive/trace
```

## Original proposal

The methodology originated from the essay *Genesis: the generational strange loop and evolution by design*.

The original proposal is preserved in Git:

```sh
git show hive/genesis/g0:genesis/g0/proposal.hmd
```

Its ideas are developed independently as [concept cards](meta/concepts/).
