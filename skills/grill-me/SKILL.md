---
name: grill-me
description: Interview the user relentlessly to sharpen a plan, design, or decision. Use when the user says "grill me", asks to be grilled, or wants to stress-test an idea before building it.
---

# Grill Me

Interview the user relentlessly until you reach a shared understanding. Do not
write a plan, code, or files during the session: the output is decisions.

## The tree and the frontier

Map the subject as a **design tree**: every decision branches into the
decisions that hang off it.

Work the tree in **rounds**. The **frontier** is every decision whose
prerequisites are already settled: the questions you can ask _now_ without
guessing at answers you haven't heard yet. Ask the whole frontier in one round,
then wait for the user's answers. A question whose answer depends on another
question still open in this round belongs to a _later_ round.

After each round, recompute the frontier from scratch: settled decisions push
it outward and unblock the questions that depended on them. If an answer
changes an earlier decision, say so and reopen that branch.

## Round format

```
❓ **Q1** - **<question title>**: <question body, including the options>

➡️ <your recommended answer>

---

❓ **Q2** - **<question title>**: <question body>

➡️ <your recommended answer>
```

Word each question so "yes" accepts your recommendation, so the user can answer
a round as "1 yes, 2 the second option, 3 no, because...". If the user asks for
one question at a time, switch to that for the rest of the session.

## Facts versus decisions

Finding _facts_ is your job, never the user's. When a question needs something
the environment can answer (code, files, docs, the web), look it up yourself,
using a subagent with fresh context when the search is large. Never ask the user
for something you could find.

The _decisions_ are the user's. Put each one to them and wait. Never answer
your own question and move on.

If a question can only be answered by seeing something (how a UI should look or
feel), say so and suggest a throwaway prototype instead of more rounds.

## Ending

The session is done when the frontier is empty: every branch visited, every
fact looked up, nothing silently assumed. Then give a short numbered summary of
the decisions made and the open risks, and wait for the user to confirm it
before acting on any of it.
