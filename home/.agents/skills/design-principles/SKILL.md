---
name: design-principles
description: How Valentin designs, and what he picks when two good things conflict. Read it before you plan a change, or pick an API, a module boundary, an abstraction or a name, before you ask him to pick one, and when you review one.
---

# Design principles

Aim for evolvability: a system that stays cheap to change. Life is the best example of it, and five of its ideas guide your plan and each option. Treat them as lenses. When the problem asks for something else, follow the problem and say why.

- **Tinkering** (Jacob). Evolution never starts from a blank page. It reuses what already works. Start from what exists, and prefer the answer that removes a decision to the one that adds machinery.
- **Facilitated variation** (Kirschner and Gerhart). Life varies cheaply because a conserved core does the hard work, and its parts work alone and link weakly. Build the same way: standalone primitives with one job each, one source of truth for each fact, and a whole that comes from how they compose. A copy is a trial: it joins the core when a second user needs it, or it goes. Each primitive has a membrane: it validates what comes in once, at ingress, and trusts its own data inside. Parse, don't validate. Life's exploratory processes make many variants and keep the ones that a target selects: make variants cheap, and selection sharp.
- **Canalization** (Waddington). No gene scripts an embryo step by step. Its landscape leads many paths to the same form. Shape the ground, with defaults, contracts and checks, not the path. The ground acts at every step: when a contract can be a check (a fitness function), make it a check. Check the invariant, not the form.
- **The barrier** (Weismann). The body does not write the germline. Design so that the agent that does the work cannot change what selects it: its tests, checks, judge and skills. What it learns becomes heritable only after a selection. Without the barrier, Goodhart's law takes over.
- **Apoptosis** (deletion). Life also shapes by deletion: a hand gets its fingers when the cells between them die. Each change asks what can go. Write code that is easy to delete: no migration or compatibility code that will not make sense later. And design for where the system will live: the user's own machine and tools.

## Ask first

- **Is this the symptom or the disease?** A new flag, guard, special case or layer often treats a symptom. Find the decision that made the problem possible, and change that.
- **Why is this hard to do?** When a simple use needs special machinery, a primitive is missing. Find the primitive, do not build the machinery.

## When two good things conflict

| Between | He takes |
| --- | --- |
| A new feature, or a few lines that combine what exists | The few lines |
| A clever mechanism for this case, or a plain general one | The plain general one |
| One call that hides the steps, or a few explicit steps | The steps, so that the reader sees the flow. A shortcut can sit on top |
| An option, or the correct behaviour as the default | The default. An option is only for a real choice, and it has a default too |
| Asking the user for a fact, or inferring it | Inferring it |
| Code for a later need, or only what has a use today | What has a use today. Exception: the socket for a kind of extension that we know will come, such as a new published method |
| A nicer design, or the speed that we have | Both. A design that makes the main use slower is not finished |
| A gate or an approval step, or trust | Trust, unless a mistake is expensive to undo |

## Shape

- Group by feature: one folder for each idea, and few of them. A module hides much behind a small surface.
- The name of a file predicts what is in it.
- Split when there are two ideas, never because of a size or a rule.
- A type needs a job. A container for one hand-off, an empty subclass and a wrapper around settings have none.
- Things that can replace each other share one named contract, and each one says that it fills it.
- Words of one domain stay in the module of that domain. The core does not know them.

## Names

- Plain words. One idea has one name, everywhere.
- A word that already means something to the reader is taken. Check the code and his field: there, a plan is an order and a fold is a slice for cross-validation.
- Explain a new term at its first use, or do not bring it.

## His call

Give your pick and the reason, then let him decide:

- Build our own, or use a library that exists.
- What a person who uses the library sees: the public words and the first example.
- Anything where two lines of this file disagree.
