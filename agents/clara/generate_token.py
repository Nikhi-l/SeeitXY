#!/usr/bin/env python3
"""
LiveKit Token Generator for SeeitXY

Usage:
    python generate_token.py              # Clara room token for phone (default)
    python generate_token.py --gemini     # Gemini room token for phone
    python generate_token.py --glasses    # Gemini room token for glasses participant

Three participants in Gemini mode:
  - Phone (ios-user): publishes audio only, subscribes to agent audio
  - Glasses (glasses): publishes video only (camera), subscribes to nothing
  - Agent (clara-agent): Gemini RealtimeModel sees glasses video, hears phone audio

Requires:
    pip install livekit-api

Set environment variables or edit the values below:
    LIVEKIT_API_KEY - Your LiveKit API key
    LIVEKIT_API_SECRET - Your LiveKit API secret
"""

import os
import sys
from datetime import timedelta

try:
    from livekit.api import AccessToken, VideoGrants, RoomConfiguration, RoomAgentDispatch
except ImportError:
    print("Error: livekit-api not installed. Run: pip install livekit-api")
    exit(1)


def generate_token(
    api_key: str,
    api_secret: str,
    room_name: str = "clara-room",
    identity: str = "ios-user",
    name: str = "iOS User",
    agent_name: str = "clara-agent",
    valid_hours: int = 168,  # 7 days
) -> str:
    """Generate a LiveKit access token for iOS client."""

    token = (
        AccessToken(api_key, api_secret)
        .with_identity(identity)
        .with_name(name)
        .with_ttl(timedelta(hours=valid_hours))
        .with_grants(VideoGrants(
            room=room_name,
            room_join=True,
            room_create=True,
            can_update_own_metadata=True,
        ))
        .with_room_config(RoomConfiguration(
            agents=[RoomAgentDispatch(agent_name=agent_name)]
        ))
    )

    return token.to_jwt()


if __name__ == "__main__":
    # Get credentials from environment
    api_key = os.getenv("LIVEKIT_API_KEY")
    api_secret = os.getenv("LIVEKIT_API_SECRET")

    missing = []
    if not api_key:
        missing.append("LIVEKIT_API_KEY")
    if not api_secret:
        missing.append("LIVEKIT_API_SECRET")

    if missing:
        print("=" * 60)
        print("LiveKit Token Generator")
        print("=" * 60)
        print()
        print(f"ERROR: Missing required environment variable(s): {', '.join(missing)}")
        print()
        print("Get your API key and secret from LiveKit Cloud:")
        print("  1. Go to https://cloud.livekit.io")
        print("  2. Select your project (rutx-f25gela4)")
        print("  3. Go to Settings > Keys")
        print("  4. Copy both API Key and API Secret")
        print()
        print("Then run:")
        print("  export LIVEKIT_API_KEY='your-api-key-here'")
        print("  export LIVEKIT_API_SECRET='your-secret-here'")
        print("  python generate_token.py")
        print()
        print("Or run directly:")
        print("  LIVEKIT_API_KEY='your-api-key' LIVEKIT_API_SECRET='your-secret' python generate_token.py")
        print("=" * 60)
        exit(1)

    # Check flags
    is_gemini = "--gemini" in sys.argv
    is_glasses = "--glasses" in sys.argv

    agent_name = "clara-agent"

    if is_glasses:
        # Token for glasses participant — video-only, Gemini room
        room_name = "gemini-room"
        identity = "glasses"
        name = "XY K900 Glasses"
        label = "Glasses (video-only)"
    elif is_gemini:
        # Token for phone — audio-only, Gemini room
        room_name = "gemini-room"
        identity = "ios-user"
        name = "iOS User"
        label = "Gemini Vision (phone)"
    else:
        # Token for phone — Clara room
        room_name = "clara-room"
        identity = "ios-user"
        name = "iOS User"
        label = "Clara (phone)"

    # Generate token
    token = generate_token(
        api_key, api_secret,
        room_name=room_name,
        identity=identity,
        name=name,
        agent_name=agent_name,
    )

    print("=" * 60)
    print(f"LiveKit Token Generated Successfully! ({label})")
    print("=" * 60)
    print()
    print(f"  Room:     {room_name}")
    print(f"  Identity: {identity}")
    print(f"  Agent:    {agent_name}")
    print()
    print("Token:")
    print()
    print(token)
    print()
    if is_glasses:
        print("=" * 60)
        print("Send to Bridge app via BT SPP:")
        print(f'{{"cmd":"start_livekit","url":"wss://rutx-f25gela4.livekit.cloud","token":"{token}"}}')
        print("=" * 60)
    elif is_gemini:
        print("=" * 60)
        print("Update VoiceSessionManager.swift geminiLiveKitToken:")
        print(f'private static let geminiLiveKitToken = "{token}"')
        print("=" * 60)
    else:
        print("=" * 60)
        print("Update VoiceSessionManager.swift liveKitToken:")
        print(f'private static let liveKitToken = "{token}"')
        print("=" * 60)
