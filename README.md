
# Bellwright Dedicated Server (Docker + Wine)

Unofficial Docker wrapper for Bellwright Dedicated Server

A containerized Bellwright Dedicated Server running on Linux via Wine and Xvfb, supporting both Steam and Windows Xbox App (GDK) clients via Epic Online Services (EOS) Crossplay, with graceful shutdown handling over the Mist admin TCP socket.

## Features

- Runs Windows Dedicated Server on Linux: Executes BellwrightServer-Win64-Shipping.exe inside a headless virtual display (xvfb-run) using Wine.
- Crossplay & Windows Xbox App (GDK) Support: Configured for EOS Crossplay out of the box so both Steam and Microsoft Store / Xbox PC App clients can connect.

## Prerequisites

- Docker & Docker Compose (or Portainer)
- Router Port Forwarding: Forward the following UDP ports on your router to your Docker host's local LAN IP:
	- 7850/udp — Game traffic
	- 27165/udp — Steam query port
	- 27265/udp — Mist server browser ping port

**Important:** Make sure /udp is explicitly included in your Docker port mappings. Docker defaults to TCP when /udp is omitted, which causes server browser pings and client connection attempts to time out.


## Quick Start

Clone this repository and launch the server using Docker Compose:
bash
docker compose up -d --build


## Environment Variables

| Variable |	Default	| Description |
| --- | --- | --- |
| SERVER_NAME | Bellwright | Server	Name displayed in the in-game server browser. |
| SAVE_FILE |	World	| Name of the world save file.
| MAX_PLAYERS |	8	| Maximum concurrent players (MaxSessionPlayers).
| GAME_PORT	| 7850 | Primary UDP gameplay port.
| QUERY_PORT | 27165 |Steam query port.
| PING_PORT |	27265 | Mist server browser ping port (required for browser visibility).
| FPS_CAP |	60 | Server tick/FPS cap (-ServerFpsCap).
| PLATFORM_MODE | Crossplay | Allowed platforms (Crossplay, Steam, Xbox). Use Crossplay for Windows Xbox App (GDK) clients.
| MIST_SERVER_PASSWORD |(unset)	| Optional server join password. Leave unset for a public server.
| MIST_ADMIN_PORT | 27900	| Localhost-only TCP port used by entryscript.sh for graceful shutdowns.
| MIST_ADMIN_SECRET	| (auto-generated) | Random 32-byte hex secret generated at startup if not provided.
| USER_DIR | /home/steam/data/servers/default	| Directory for saves, mods, and logs inside the container.

## Disclaimer

Bellwright and Donkey Crew are trademarks of their respective owners and that this repository is an unofficial community tool not affiliated with or endorsed by Donkey Crew or Valve.
