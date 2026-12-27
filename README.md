# claude-docker
Runs Claude Code in a Docker container per project, in the VSCodium panel or in a terminal. Claude sees only the project it is started in, not the rest of the home folder.

| File | Purpose |
|---|---|
| claude-panel.sh | Started by the VSCodium extension. Uses the container for the projects in projects.txt |
| claude-terminal.sh | Starts Claude, or any other command, in the container of the current project |
| projects.txt | Projects that use the container in the panel |
| template/claude-docker/ | Starting point for the `claude-docker/` folder of a new project |

Each project has its own `claude-docker/Dockerfile` with the tools it needs.

## Set up a computer
1. Install Docker (Debian):
   ```
   sudo apt install docker.io docker-cli docker-buildx
   sudo usermod -aG docker $USER
   ```
   Log out and in again. The docker group is equivalent to root.
2. Clone this repository to `~/Projects/claude-docker`.
3. Add this to the VSCodium user settings, with the path on this computer. The extension ignores it in project settings.
   ```json
   "claudeCode.claudeProcessWrapper": "/home/USER/Projects/claude-docker/claude-panel.sh"
   ```
4. Log in once for each project, see step 3 below. Then run "Developer: Reload Window" in VSCodium.

## Add a project
1. Copy the template and add the tools the project needs to its Dockerfile:
   ```
   cp -r ~/Projects/claude-docker/template/claude-docker ~/Projects/PROJECT/
   ```
2. Add the project folder to `projects.txt`.
3. Build the image and log in, in a terminal:
   ```
   cd ~/Projects/PROJECT
   ~/Projects/claude-docker/claude-terminal.sh
   ```
   Accept the folder trust question and log in. If the browser ends on a localhost error, open the URL from the terminal and paste the code back. Leave with `/exit`.
4. Reload the VSCodium window. To check, ask Claude to run `ls /home/USER` with your user name: it should show only `Projects`.

## Daily use
```
claude-terminal.sh                 start Claude Code
claude-terminal.sh claude --continue
claude-terminal.sh bash            shell, or any other command
claude-terminal.sh build           rebuild after a change to the Dockerfile
claude-terminal.sh update          rebuild with the newest Claude Code and base image
```
There is nothing to stop: the container is removed when the command ends. `docker ps` lists the running ones.

## Good to know
- The login and settings are in the Docker volume `PROJECT-claude-config`, one per project and computer. The image is `PROJECT-claude`. PROJECT is the folder name in lower case, so two projects with the same folder name would share both.
- Chat history and memory of the project are shared with `~/.claude/projects` on the host.
- Commit in the container, push from the host. There are no SSH keys in the container, and git hooks and git config are read-only.
- `claude-docker/` in the project is read-only for Claude. Edit it on the host.
- Network access is not restricted.
- The scripts here run on the host. Never mount this folder, or all of `~/Projects`, in a container.
- A Dockerfile must set `CLAUDE_CONFIG_DIR` to `<home of its user>/.claude`, and accept the build arguments `HOST_UID`, `HOST_GID` and `CLAUDE_REFRESH`.
