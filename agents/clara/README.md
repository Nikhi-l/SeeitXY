# Seeit Voice Agent

AI-powered voice assistant for the See It Glass platform.

## Overview

Seeit is a Python-based voice agent that uses LiveKit for real-time communication. It provides:

- Voice interaction via WebRTC
- Health tracking and reminders
- Image analysis from smart glasses
- Medication management

## Requirements

- Python 3.11+
- LiveKit server access
- API keys for:
  - OpenAI (GPT-4o for vision/LLM)
  - Deepgram (speech-to-text)
  - Cartesia (text-to-speech)

## Setup

```bash
cd agents/clara
cp .env.example .env
# Edit .env and add your real keys
pip install -r requirements.txt
python agent.py download-files  # Download VAD model
```

If your default `python3` is older than 3.11, run with `uv`:

```bash
cd agents/clara
uv run --python 3.13 --with-requirements requirements.txt python agent.py dev
```

## Environment Variables

Create a `.env` file with:

```
OPENAI_API_KEY=your_openai_key
LIVEKIT_URL=wss://rutx-f25gela4.livekit.cloud
LIVEKIT_API_KEY=your_livekit_key
LIVEKIT_API_SECRET=your_livekit_secret
DEEPGRAM_API_KEY=your_deepgram_key
CARTESIA_API_KEY=your_cartesia_key
```

## Running

### Local Development

```bash
python3 agent.py dev
```

### Console Testing

```bash
python3 agent.py console
```

### Production Worker

```bash
python3 agent.py start
```

### Docker

```bash
docker build -t seeit-agent .
docker run --env-file .env seeit-agent
```

## Architecture

```
iOS App → LiveKit Cloud → Seeit Agent
                              │
                              ├── OpenAI GPT-4o (vision/LLM)
                              ├── Deepgram Nova-2 (STT)
                              └── Cartesia Sonic-3 (TTS)
```

## Data Files

- `data/user_profile.json` - User information and contacts
- `data/health_journal.json` - Health issues, medications, events
