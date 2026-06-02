# Development Environment

## Project layout

Projects live under `~/projects/`, each in its own subdirectory:

```
~/projects/
├── <project>/
│   ├── src/           source code
│   ├── artifacts/     build outputs, logs, generated files
│   ├── node_modules/  npm dependencies (Node.js)
│   └── .venv/         Python virtual environment
```

## Available tools

- **Node.js** LTS + npm, TypeScript (`tsc`, `ts-node`), nodemon
- **Python 3** + pip + venv
- **Claude Code CLI** (`claude`)
- **System**: git, curl, wget, jq, unzip, bash, build tools

## Tips

- Write build outputs, logs, and generated files to `artifacts/` within the project directory
- Use `ls ~/projects/` to list all projects
- Create a new project: `mkdir -p ~/projects/<name>/src ~/projects/<name>/artifacts`
