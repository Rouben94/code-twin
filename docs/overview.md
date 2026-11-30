# CodeTwin Overview

CodeTwin lets an AI agent work on your TwinCAT PLC project the way you would: it reads the code, changes it, builds the project and fixes the errors. Everything happens in your own TwinCAT XAE Shell, on your own AI subscription.

## The parts

```mermaid
flowchart LR
    you(["You"]) --> chat["CodeTwin Chat<br/>(window in the shell)"]
    you --> cli["Copilot CLI /<br/>Copilot app"]
    chat --> ai["AI<br/>(GitHub Copilot or Claude)"]
    cli --> ai
    ai -- "tool calls" --> ext
    subgraph shell["TwinCAT XAE Shell"]
        ext["CodeTwin extension"] --> project["Your PLC project"]
    end
```

- **CodeTwin extension**: runs inside TwinCAT XAE Shell and gives the AI tools to list, read, write, create, rename, delete and build PLC elements.
- **CodeTwin Chat**: a chat window in the shell (**Tools > CodeTwin > Chat**). It already knows which solution is open and which POU you are looking at.
- **`twincat` agent and skills**: the TwinCAT know-how the AI follows: naming, Structured Text, OOP, data types, compiler errors, TcUnit, motion, and a live Beckhoff InfoSys search.
- **Copilot CLI / Copilot app**: can use the same tools from outside the shell through the `twincat` plugin. The plugin finds the shell that has your project open, or starts one.

## What happens when you ask something

```mermaid
sequenceDiagram
    actor You
    participant Chat as CodeTwin Chat
    participant AI as AI agent
    participant Shell as TwinCAT XAE Shell
    You->>Chat: "Add F_Add and call it from MAIN"
    Chat->>AI: prompt + open solution + active POU
    AI->>Shell: read MAIN
    AI->>Shell: create F_Add, change MAIN
    AI->>Shell: build
    Shell-->>AI: errors and warnings
    AI->>Shell: fix and build again
    AI-->>Chat: summary of the changes
    Chat-->>You: answer
```

The changes appear in the open editors right away; nothing is activated or downloaded to a PLC.

## You stay in control

- Reading the project and using the CodeTwin tools runs without asking. Anything else (shell commands, files outside the project, web access) asks first in the chat.
- **Plan** mode lets the agent propose a plan and wait for your approval before it changes anything.
- A **private chat** (lock button) is not saved.
- CodeTwin never sees your credentials. Copilot CLI or Claude Code handle the sign-in.

## Build from source

```powershell
dotnet build CodeTwin.slnx -c Release
tools\Install-TcXaeShell.ps1
```

The first command builds everything for TcXaeShell 17.0 (TwinCAT 4026); add `-p:TcXaeShell=15` to build the extension for TcXaeShell 15.0 (TwinCAT 4024). The second installs the extension into whichever shell is installed (close the shell first). `installer\Build-Setup.ps1` builds the full setup into `artifacts\` and needs [Inno Setup 6](https://jrsoftware.org/isinfo.php).

## Release

Merges into `main` are built and tested but not released. To release, run the **CI** workflow on `main` from the Actions tab with **Publish a GitHub release** ticked. The version is the last release plus a bump:

- **MAJOR** when **Major release** is ticked (`0.4.1` → `1.0.0`).
- **MINOR** when a `feature/` branch was merged since the last release (`0.4.1` → `0.5.0`).
- **PATCH** otherwise, for `bugfix/` and other branches (`0.4.1` → `0.4.2`).

`code-twin-chat.exe` and `code-twin-mcp.exe` bundle the .NET 10 runtime, so Microsoft Update does not patch it on users' machines. They get the runtime of the .NET SDK that CI builds with (`global.json`): after a .NET security patch, raise the SDK version there and release.
