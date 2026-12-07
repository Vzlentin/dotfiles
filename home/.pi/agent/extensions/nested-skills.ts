import { existsSync, readFileSync, statSync } from "node:fs";
import { homedir } from "node:os";
import { dirname, isAbsolute, join, relative, resolve, sep } from "node:path";

import { loadSkillsFromDir, stripFrontmatter } from "@earendil-works/pi-coding-agent";
import type { ExtensionAPI, Skill } from "@earendil-works/pi-coding-agent";

function isDirectory(path: string): boolean {
  try {
    return statSync(path).isDirectory();
  } catch {
    return false;
  }
}

function isStrictlyInside(root: string, candidate: string): boolean {
  const rel = relative(root, candidate);
  return rel !== "" && rel !== ".." && !rel.startsWith(`..${sep}`) && !isAbsolute(rel);
}

function findGitRoot(startDir: string): string | null {
  let directory = startDir;
  while (true) {
    if (existsSync(join(directory, ".git"))) {
      return directory;
    }
    const parent = dirname(directory);
    if (parent === directory) {
      return null;
    }
    directory = parent;
  }
}

function isUserAgentsSkillPath(filePath: string): boolean {
  const userAgentsSkillsDir = join(resolve(homedir()), ".agents", "skills");
  return isStrictlyInside(userAgentsSkillsDir, resolve(filePath));
}

function escapeXml(value: string): string {
  return value
    .replace(/&/g, "&amp;")
    .replace(/</g, "&lt;")
    .replace(/>/g, "&gt;")
    .replace(/"/g, "&quot;")
    .replace(/'/g, "&apos;");
}

export function findAncestorSkillDirectories(cwd: string): string[] {
  const resolvedCwd = resolve(cwd);
  const home = resolve(homedir());
  const insideHome = isStrictlyInside(home, resolvedCwd);

  if (resolvedCwd === home) {
    return [];
  }

  const stopAt = insideHome ? null : findGitRoot(resolvedCwd);
  if (!insideHome && !stopAt) {
    return [];
  }

  const skillDirectories: string[] = [];
  let directory = resolvedCwd;

  while (true) {
    if (insideHome && directory === home) {
      break;
    }

    const skillsDirectory = join(directory, ".agents", "skills");
    if (isDirectory(skillsDirectory)) {
      skillDirectories.push(skillsDirectory);
    }

    if (stopAt && directory === stopAt) {
      break;
    }

    const parent = dirname(directory);
    if (parent === directory) {
      break;
    }
    directory = parent;
  }

  return skillDirectories;
}

export function findDeepestSkills(skillDirectories: string[]): Map<string, Skill> {
  const skills = new Map<string, Skill>();
  for (const dir of skillDirectories) {
    for (const skill of loadSkillsFromDir({ dir, source: "agents" }).skills) {
      if (!skills.has(skill.name)) {
        skills.set(skill.name, skill);
      }
    }
  }
  return skills;
}

// Same block that Pi builds for /skill:name, which always uses the first skill loaded with that name.
export function expandSkillCommand(text: string, skills: Map<string, Skill>): string | undefined {
  const match = /^\/skill:(\S+)(?:\s+([\s\S]*))?$/.exec(text);
  const skill = match && skills.get(match[1]);
  if (!skill) {
    return undefined;
  }

  let rawContent: string;
  try {
    rawContent = readFileSync(skill.filePath, "utf-8");
  } catch {
    return undefined;
  }

  const body = stripFrontmatter(rawContent).trim();
  const block = `<skill name="${escapeXml(skill.name)}" location="${escapeXml(skill.filePath)}">\nReferences are relative to ${skill.baseDir}.\n\n${body}\n</skill>`;
  const args = match[2]?.trim();
  return args ? `${block}\n\n${args}` : block;
}

export default function ancestorAgentSkills(pi: ExtensionAPI): void {
  let deepestSkills = new Map<string, Skill>();

  // Pi stops its own .agents/skills search at the Git root and loads ~/.agents/skills before
  // extension paths. When names collide, Pi keeps the first skill, so a client skill above the
  // repository would lose to the user skill. The hooks below let deeper ancestor skills override
  // user skills from ~/.agents/skills without clobbering project-local skills.
  pi.on("resources_discover", (event, ctx) => {
    const skillPaths = ctx.isProjectTrusted() ? findAncestorSkillDirectories(event.cwd) : [];
    deepestSkills = findDeepestSkills(skillPaths);
    return { skillPaths };
  });

  pi.on("input", (event) => {
    const match = /^\/skill:(\S+)/.exec(event.text);
    if (!match) {
      return { action: "continue" };
    }

    const activeCommand = pi
      .getCommands()
      .find((command) => command.source === "skill" && command.name === `skill:${match[1]}`);
    if (!activeCommand || !isUserAgentsSkillPath(activeCommand.sourceInfo.path)) {
      return { action: "continue" };
    }

    const text = expandSkillCommand(event.text, deepestSkills);
    return text === undefined ? { action: "continue" } : { action: "transform", text };
  });

  pi.on("before_agent_start", (event) => {
    const options = event.systemPromptOptions;
    options.skills = options.skills.map((skill) =>
      isUserAgentsSkillPath(skill.filePath) ? (deepestSkills.get(skill.name) ?? skill) : skill,
    );
  });
}
