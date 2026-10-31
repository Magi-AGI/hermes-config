# WebSocket CLI bridge pattern

Use this when a chat-first local agent supports a WebSocket channel but the user wants a terminal/CLI-like interface rather than Telegram/Slack/etc.

## Decision rule

Prefer a local WebSocket bridge when:

- the agent has a native WebSocket channel adapter;
- the user wants direct CLI-like access or wants to avoid creating a bot;
- the agent can reach `host.docker.internal` from Docker; and
- a small local server can translate terminal input/output into the agent's frame format.

Do not build a bridge blindly. First inspect the adapter source for its exact frame contract and auth behavior.

## Common frame contract

Many simple adapters use this shape:

```json
// server -> agent
{"type":"user_message","seq":1,"text":"hello"}

// agent -> server
{"type":"agent_message","client_seq":"uuid-or-id","text":"reply"}

// agent -> server immediately after reconnect
{"type":"resume","last_seen_seq":1}

// server -> agent acknowledgement
{"type":"ack","seq":null,"client_seq":"uuid-or-id"}
```

Keep a monotonic `seq` for user messages. On reconnect, replay queued messages with `seq > last_seen_seq` if the adapter expects that behavior.

## Secure launch shape

1. Start the local WebSocket server with a bearer token generated in-process.
2. Start the container with `WS_URL=ws://host.docker.internal:<port>/<path>` and `WS_TOKEN=<generated-token>`.
3. Pass the model API key through a hidden prompt or inherited environment variable, never through chat.
4. Redact the WebSocket token and model key from any log tailing.
5. Self-test the bridge with a fake WebSocket client before launching the real agent.

## Verification checklist

- The bridge receives the agent's `resume` frame.
- A terminal-entered message is sent as `user_message` and logged with its sequence number.
- The bridge receives at least one `agent_message` and prints it to the terminal.
- `docker inspect` shows the intended pinned image digest and running state.
- Logs contain no unredacted API keys, bot tokens, or bridge bearer tokens.
