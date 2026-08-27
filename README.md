# lema-skills

Pedro Carvalho's skills. Five skills, one repository:

| Skill | What it does | Docs |
|---|---|---|
| `lema-beautify` | Builds websites that do not look AI-generated. Sourcing, one signature moment, a hard anti-slop gate, and a browser verify loop. | `lema-beautify/README.md` |
| `lema-cleanup` | Repo-wide removal of dead code, unused dependencies, vestigial docs, dead routes, spent feature flags. Detector-driven, every cut verified, anything that fails the gate is reverted. | `lema-cleanup/SKILL.md` |
| `lema-espec` | Turns a rascunho, e-mail or chat log into a Lean Technical Specification for LEMA's Bitrix24, hunting gaps and edge cases first. | `lema-espec/SKILL.md` |
| `lema-releases` | Turns deliveries and bug fixes into LEMA release communication: the customer notification (Central de Notificacoes) plus the internal Bitrix feed post, kept aligned. | `lema-releases/SKILL.md` |
| `lema-roteiro` | Writes the video script for a "UNO: Padrao LEMA" screen recording where the Product Owner explains a new functionality to RPPS end users. | `lema-roteiro/SKILL.md` |

## Install

### All skills at once (recommended)

```bash
npx skills add PedroCarvalho768/lema-skills -g --all
```

The CLI clones the repo, detects the five skills in the subdirectories, and
installs all of them for every supported agent. Restart your agent and run
`skills list -g` to confirm.

### A single skill

```bash
npx skills add PedroCarvalho768/lema-skills -g --skill lema-beautify
```

### As Claude Code plugins (via the marketplace)

```bash
claude plugin marketplace add PedroCarvalho768/lema-skills
claude plugin install lema-beautify@pedro-skills -y   # repeat for each skill
claude plugin details lema-beautify@pedro-skills
```

`lema-beautify` is also published standalone at
[`PedroCarvalho768/lema-beautify`](https://github.com/PedroCarvalho768/lema-beautify).

## Updating

```bash
npx skills update lema-beautify    # or any skill name, or all with no args
```

## License

Each skill carries its own license in `.claude-plugin/plugin.json`.