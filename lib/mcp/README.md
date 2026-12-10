## MCP tools

With `mcp.enabled` on, MCP clients connected to Kheeper with permission to change servers can call this image's tools on this server.
Kheeper relays each call to `kheeper-mcp-relay` on the server, which runs it as the unprivileged `kheeper-mcp` user and posts the result back; nothing on the server listens for it.
Kheeper's own `kheeper.*` tools, like draining before a reboot, run whether or not it's on.
