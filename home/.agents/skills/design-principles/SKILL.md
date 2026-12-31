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
