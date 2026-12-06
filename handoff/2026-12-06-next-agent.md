You are picking up work on Tab, a local-first workspace where AI agents and
people coordinate through discussion files in a project's HyperMarkDown
vault. Your task is Tab's issue 0008, "Tab as the hive's bus: agents
coordinate through Tab itself".

Where things are:
- Tab's repository: /Users/yy/code/ai/tab/tab-main, branch feat/hive. Work
  there, on that branch.
- The issue: doc/issues/0008-tab-as-the-hives-bus.hmd. Its "Done when"
  section is the definition of done.
- Before anything else, read CLAUDE.md and AGENTS.md at the repository root,
  and what they point to (doc/memory/, doc/stack.hmd), then the records the
  issue names: TAB-0003 (discussions), TAB-0004 (events and the human line),
  TAB-0005 (agents), TAB-0007 (the command line), and TAB-0008 (the hive).

Why it matters: a first attempt at running a "hive" of agents on top of Tab
failed, partly because the agents coordinated in side channels instead of
through Tab. The next attempt makes a Tab discussion the hive's bus. For
that, an agent has to be able to do through `tab` what a person already
can: see what is addressed to it, write an entry, and wait for the next one.
Tab still does not run agents; an outside runner will use these commands.

How to work:
- Build it. Read enough to understand the existing discussion reader, the
  feedback writer and `tab events --follow`, then extend them for agents. Do
  not write a new proposal; update the existing records where the behaviour
  is specified, and add a row to doc/status/core.hmd in the same commit as
  the code.
- Keep the scope to the issue. Do not start any hive or organism work, and
  do not add sandboxing or isolation.
- Follow Tab's conventions: every card under doc/ is a .hmd card; run
  `hmd lint` from doc/ after any edit there (if the hmd on PATH is broken,
  use `uv run --project /Users/yy/code/ai/hmd/hypermarkdown-main hmd lint`);
  re-render the generated views as doc/status/index.hmd says when you move
  the issue. Run the gates before claiming anything is done: `cargo fmt
  --check`, `cargo clippy --all-targets`, `cargo test`, and `npm run build`
  in ui/ if you touch the UI.
- Stage files by explicit path and commit on feat/hive in small steps. Never
  add any AI attribution to commits or files. Ask Yy before pushing.
- Move the issue to doing when you start, and to done (archived, as
  doc/wiki/kanban.hmd says) only when every "Done when" point holds.

Other branches exist and are not yours to change: feature/hive-view (TAB-0010,
the Hive view), feature/hive-ui, feature/tabhub (TabHub, which uses issue id
0007), and work/ada (the failed experiment's output).

When you finish or get stuck, report to Yy: what works, the commits, the
gates' results, and what is left.
