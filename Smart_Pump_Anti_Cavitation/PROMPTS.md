# Shared Agent Prompt Log - Smart_Pump_Anti_Cavitation

Every agent (Claude Code, GitHub Copilot, Gemini) reads this file for the live task
context. New entries are appended by the hub's "Compose a shared AI prompt" (option 5).

## 2026-06-25 - seed
**Task:** Stand up the anti-cavitation pump project. Next: ESP32 I2C firmware skeleton
for MPU6050 (0x68) + MLX90614 (0x5A) on SDA=GPIO21 / SCL=GPIO22, and a MATLAB pump
cavitation model (NPSH, cavitation number sigma) in 02_Simulation.

**Routing:**
- Claude Code (executor): firmware + simulation scaffolding, MCP validation.
- GitHub Copilot (inline): autocomplete in the open files.
- Gemini (architect): NPSH / cavitation physics + controller matrices.

Shared context: CLAUDE.md + WORKSPACE_BRIDGE.md in this folder.
