# TD01 - Teaching Assistant Review & System Architecture

## Architecture Diagram
+-----------------------------------------------------------------------------------+
| ChromeOS Flex (Host Platform)                                                     |
|                                                                                   |
|  +-----------------------------------------------------------------------------+  |
|  | Debian Container ("penguin" - Native Crostini Environment)                  |  |
|  |                                                                             |  |
|  |  [Terminal / VS Code] ------ (HTTP Request: curl)                           |  |
|  |           |                               |                                 |  |
|  |           v                               v                                 |  |
|  |   [Git Tracking: main]         [Host Loopback: 127.0.0.1]                   |  |
|  |   (scripts/, evidence/)                   |                                 |  |
|  |                                    Port 8080:8080                           |  |
|  |                                           |                                 |  |
|  |  +----------------------------------------v------------------------------+  |  |
|  |  | Docker Engine (v29.8.1)                                              |  |  |
|  |  |                                                                      |  |  |
|  |  |  +----------------------------------------------------------------+  |  |  |
|  |  |  | Container: td01-web                                            |  |  |  |
|  |  |  | Image: nginxinc/nginx-unprivileged:1.29-alpine                 |  |  |  |
|  |  |  | Service: Unprivileged NGINX Process (Port 8080)               |  |  |  |
|  |  |  +----------------------------------------------------------------+  |  |  |
|  |  +----------------------------------------------------------------------+  |  |
|  +-----------------------------------------------------------------------------+  |
+-----------------------------------------------------------------------------------+

## Narrative & Division of Work

### Student Idea & Execution (Kandarp)
- **Environment Selection:** Identified that ChromeOS Flex runs a native Debian environment, eliminating the need for Windows WSL configurations.
- **Hands-on Debugging:** Executed environment commands, identified missing system utilities (`lsb-release`), and resolved package dependencies manually.
- **Integrity & Real Execution:** Challenged quick-fix options to ensure authentic command execution and genuine findings.
- **Repository Maintenance:** Set up Git identity, committed evidence, and managed project status.

### AI Teaching Assistant Support
- **Scripting Standards:** Formatted defensive shell script (`scripts/td01-run.sh`) adhering to project guidelines.
- **Diagrams & Context:** Generated ASCII system architecture diagram and structured technical observations.
- **Scan & Workflow Resolution:** Resolved Git repository root errors and verified code compliance via `scan_submission.sh`.
