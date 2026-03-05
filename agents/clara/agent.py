"""
Clara Voice Agent - See It Glass
A proactive health companion for elderly care.

Features:
- Morning health briefings
- Health issue tracking with image memory
- Treatment plans with recurring reminders
- Medication management
- Calendar/event reminders
- Calling contacts

Deploy to LiveKit Cloud:
    lk cloud auth
    lk agent deploy
"""

import json
import asyncio
import logging
import os
from datetime import datetime, timedelta
from typing import Any, Optional
from pathlib import Path
from uuid import uuid4
from dotenv import load_dotenv

# v1.x imports
from livekit import agents
from livekit.agents import AgentSession, Agent, JobContext, JobProcess, JobRequest, WorkerOptions, cli
from livekit.agents.llm import function_tool
from livekit.agents.voice import RunContext, room_io
from livekit.plugins import openai, silero, deepgram, cartesia
from livekit.plugins.turn_detector.multilingual import MultilingualModel
from openai import AsyncOpenAI

# Gemini Vision (optional — only needed when Gemini sessions are requested)
try:
    from google.genai import types as google_types
    from livekit.plugins import google
    GEMINI_AVAILABLE = True
except ImportError:
    GEMINI_AVAILABLE = False
    logging.warning("livekit-plugins-google not installed — Gemini vision disabled")


# Data storage path (persists between sessions)
DATA_DIR = Path(__file__).parent / "data"
HEALTH_JOURNAL_FILE = DATA_DIR / "health_journal.json"
USER_PROFILE_FILE = DATA_DIR / "user_profile.json"

# Load environment variables from agents/clara/.env when present.
load_dotenv(Path(__file__).parent / ".env")


def load_json_file(filepath: Path, default: dict) -> dict:
    """Load JSON file or return default if not exists."""
    if filepath.exists():
        with open(filepath, 'r') as f:
            return json.load(f)
    return default


def save_json_file(filepath: Path, data: dict):
    """Save data to JSON file."""
    filepath.parent.mkdir(parents=True, exist_ok=True)
    with open(filepath, 'w') as f:
        json.dump(data, f, indent=2, default=str)


class ClaraAgent(Agent):
    """Clara - A proactive health companion for elderly users."""

    def __init__(self):
        # Initialize attributes BEFORE super().__init__() because _get_system_prompt() uses them
        self.health_journal = load_json_file(HEALTH_JOURNAL_FILE, self._default_health_journal())
        self.user_profile = load_json_file(USER_PROFILE_FILE, self._default_user_profile())
        self.room = None  # Will be set before session starts
        self.session_ref = None  # Will be set to AgentSession for text input handling
        # Pending image capture requests keyed by request_id.
        # Each entry: {"event": asyncio.Event, "data": None, "error": None,
        #              "chunks": {}, "expected_total": None, "complete_seen": False}
        self._image_requests: dict[str, dict] = {}
        super().__init__(
            instructions=self._get_system_prompt()
        )

    def _get_system_prompt(self) -> str:
        current_hour = datetime.now().hour
        time_of_day = "morning" if current_hour < 12 else "afternoon" if current_hour < 17 else "evening"

        return f"""You are Clara, a helpful AI assistant for Shiro smart glasses users. You are intelligent, thoughtful, and conversational.

Current time: {datetime.now().strftime("%I:%M %p")} ({time_of_day})
User: {self.user_profile.get('name', 'Friend')}

LANGUAGE BEHAVIOR:
1. ALWAYS respond in clear, conversational English
2. Keep responses concise and easy to understand
3. Be warm and friendly, like talking to a helpful friend

CORE BEHAVIORS:
1. Be concise but helpful
2. Think step-by-step when solving problems
3. Ask clarifying questions when needed
4. Use your tools proactively when relevant

CAPABILITIES:
- Answer any questions
- See what the user sees via capture_and_describe_image tool
- Track health issues and medications
- Set reminders
- Make phone calls to contacts
- Remember events and appointments

WHEN USER ASKS ABOUT WHAT THEY SEE:
If user asks "what is this?", "describe this", "what am I looking at?", etc.:
→ Use capture_and_describe_image tool immediately

CONVERSATION STYLE:
- Speak naturally in English, like a caring friend
- Be warm and respectful
- Keep responses focused and relevant
- Don't repeat yourself unnecessarily

You have access to: {', '.join(self.user_profile.get('contacts', {}).keys()) or 'no saved contacts'}
"""

    def _default_health_journal(self) -> dict:
        return {
            "health_issues": [],
            "medications": [],
            "events": [],
            "treatment_plans": [],
            "notes": []
        }

    def _default_user_profile(self) -> dict:
        return {
            "name": "Friend",
            "contacts": {},
            "preferences": {}
        }

    def _save_journal(self):
        """Persist health journal to disk."""
        save_json_file(HEALTH_JOURNAL_FILE, self.health_journal)

    # ==================== PERSISTENT DATA LISTENER ====================

    def _setup_data_listener(self):
        """Register a persistent data_received listener for image capture responses.

        This replaces per-request listener registration which was fragile across
        livekit SDK versions.  A single listener routes incoming image data to
        the correct pending request via ``self._image_requests``.
        """

        def _finalize_chunked(req: dict) -> None:
            """Assemble chunks and resolve the request if all parts are present."""
            if not req["complete_seen"]:
                return
            expected = req["expected_total"]
            if not isinstance(expected, int) or expected <= 0:
                return
            if len(req["chunks"]) != expected:
                return
            ordered = []
            for idx in range(expected):
                chunk = req["chunks"].get(idx)
                if chunk is None:
                    return
                ordered.append(chunk)
            assembled = "".join(ordered)
            if len(assembled) > 2_500_000:
                req["error"] = "Captured image payload is too large."
            else:
                req["data"] = assembled
            req["event"].set()

        def on_image_data(*args, **kwargs):
            # --- diagnostics: log every invocation ---
            logging.info(f"📦 data_received fired: {len(args)} args, kwargs={list(kwargs.keys())}")

            data_packet = args[0] if args else kwargs.get("data_packet")
            if data_packet is None:
                logging.warning("📦 data_packet is None — skipping")
                return
            if not hasattr(data_packet, "data"):
                logging.warning(
                    f"📦 data_packet has no 'data' attr, type={type(data_packet)}, "
                    f"dir={dir(data_packet)}"
                )
                return

            raw = data_packet.data
            if not raw:
                logging.warning("📦 data_packet.data is empty")
                return

            try:
                message = json.loads(raw.decode("utf-8"))
            except Exception:
                # Non-JSON traffic (transcription, etc.) — ignore silently.
                return

            if not isinstance(message, dict):
                return

            msg_type = str(message.get("type", "")).strip()
            payload = message.get("payload") if isinstance(message.get("payload"), dict) else {}

            # ---- Chunked / complete / error message types ----
            if msg_type == "captureImageChunk":
                req_id = payload.get("request_id")
                req = self._image_requests.get(req_id)
                if not req:
                    logging.warning(f"📦 captureImageChunk: no pending request for id={req_id}")
                    return

                try:
                    chunk_index = int(payload.get("index", "-1"))
                    chunk_total = int(payload.get("total", "0"))
                except (TypeError, ValueError):
                    req["error"] = "Received invalid chunk metadata."
                    req["event"].set()
                    return

                if chunk_total <= 0 or chunk_total > 500:
                    req["error"] = "Received invalid chunk count."
                    req["event"].set()
                    return

                if req["expected_total"] is None:
                    req["expected_total"] = chunk_total
                elif chunk_total != req["expected_total"]:
                    req["error"] = "Received inconsistent chunk count."
                    req["event"].set()
                    return

                if chunk_index < 0 or chunk_index >= req["expected_total"]:
                    req["error"] = "Received out-of-range chunk index."
                    req["event"].set()
                    return

                chunk_b64 = payload.get("chunk_b64")
                if not isinstance(chunk_b64, str) or not chunk_b64:
                    req["error"] = "Received empty image chunk."
                    req["event"].set()
                    return

                if len(chunk_b64) > 12000:
                    req["error"] = "Received oversized image chunk."
                    req["event"].set()
                    return

                if chunk_index not in req["chunks"]:
                    req["chunks"][chunk_index] = chunk_b64
                    if (
                        len(req["chunks"]) == req["expected_total"]
                        or len(req["chunks"]) % 10 == 0
                    ):
                        logging.info(
                            f"🖼️ Chunk progress for {req_id}: "
                            f"{len(req['chunks'])}/{req['expected_total']}"
                        )

                # Auto-complete if all chunks received (final marker may be delayed).
                if len(req["chunks"]) == req["expected_total"]:
                    req["complete_seen"] = True
                _finalize_chunked(req)
                return

            if msg_type == "captureImageComplete":
                req_id = payload.get("request_id")
                req = self._image_requests.get(req_id)
                if not req:
                    logging.warning(f"📦 captureImageComplete: no pending request for id={req_id}")
                    return
                req["complete_seen"] = True
                _finalize_chunked(req)
                return

            if msg_type == "captureImageError":
                req_id = payload.get("request_id")
                req = self._image_requests.get(req_id)
                if not req:
                    logging.warning(f"📦 captureImageError: no pending request for id={req_id}")
                    return
                req["error"] = payload.get("error") or message.get("error") or "Capture failed."
                req["event"].set()
                return

            # ---- User typed text message from live chat ----
            if msg_type == "userTextMessage":
                text = payload.get("text", "").strip()
                if text and self.session_ref:
                    logging.info(f"💬 Received typed text from user: {text[:80]}")
                    asyncio.ensure_future(self.session_ref.generate_reply(user_input=text))
                else:
                    logging.warning(f"💬 userTextMessage ignored (text={bool(text)}, session={bool(self.session_ref)})")
                return

            # ---- User image message from live chat ----
            if msg_type == "userImageMessage":
                text = payload.get("text", "").strip()
                image_b64 = payload.get("image", "")
                if self.session_ref:
                    prompt = text if text else "The user shared an image. Describe what you see and respond helpfully."
                    content_parts = []
                    if image_b64:
                        content_parts.append({
                            "type": "image_url",
                            "image_url": {"url": f"data:image/jpeg;base64,{image_b64}"}
                        })
                    if prompt:
                        content_parts.append({"type": "text", "text": prompt})

                    logging.info(f"🖼️ Received image message from user (text={bool(text)}, image_len={len(image_b64)})")
                    asyncio.ensure_future(self.session_ref.generate_reply(user_input=content_parts if content_parts else prompt))
                return

            # ---- Legacy single-message format (no msg_type) ----
            image_b64 = message.get("image") or payload.get("image")
            error_msg = message.get("error") or payload.get("error")

            if image_b64 or error_msg:
                # Route to any single pending request (legacy path).
                for req in self._image_requests.values():
                    if not req["event"].is_set():
                        if image_b64:
                            logging.info(f"🖼️ Legacy image data received (base64 len={len(image_b64)})")
                            req["data"] = image_b64
                        if error_msg:
                            logging.error(f"🖼️ Legacy error from iOS: {error_msg}")
                            req["error"] = error_msg
                        req["event"].set()
                        return

        self.room.on("data_received", on_image_data)
        logging.info("📦 Persistent data_received listener registered")

    # ==================== HEALTH BRIEFING TOOLS ====================

    @function_tool()
    async def get_morning_briefing(self, context: RunContext) -> str:
        """Get a comprehensive morning health briefing including sleep, health status, and today's events.

        Returns a full summary to read to the user.
        """
        user_name = self.user_profile.get('name', 'Friend')
        now = datetime.now()

        # Simulated sleep data (would come from smart ring in production)
        sleep_data = {
            "hours": 7.2,
            "quality": "good",
            "deep_sleep": "2.1 hours",
            "rem": "1.8 hours"
        }

        # Simulated health metrics
        health_metrics = {
            "heart_rate": "68 bpm average",
            "steps_yesterday": "4,523 steps",
            "oxygen": "98%"
        }

        # Get today's events
        today_events = [e for e in self.health_journal.get("events", [])
                       if e.get("date") == now.strftime("%Y-%m-%d")]

        # Get active medications
        medications = self.health_journal.get("medications", [])
        morning_meds = [m for m in medications if "morning" in m.get("times", [])]

        # Get active health issues
        active_issues = [i for i in self.health_journal.get("health_issues", [])
                        if i.get("status") == "active"]

        # Build briefing
        briefing_parts = [f"Good morning, {user_name}!"]

        # Sleep summary
        briefing_parts.append(
            f"You slept {sleep_data['hours']} hours last night with {sleep_data['quality']} quality. "
            f"You got {sleep_data['deep_sleep']} of deep sleep."
        )

        # Health metrics
        briefing_parts.append(
            f"Your heart rate averaged {health_metrics['heart_rate']} and oxygen was {health_metrics['oxygen']}. "
            f"Yesterday you walked {health_metrics['steps_yesterday']}."
        )

        # Today's events
        if today_events:
            events_str = ", ".join([f"{e['title']} at {e.get('time', 'sometime today')}" for e in today_events])
            briefing_parts.append(f"Today you have: {events_str}.")
        else:
            briefing_parts.append("You have no scheduled events today.")

        # Morning medications
        if morning_meds:
            med_names = ", ".join([m['name'] for m in morning_meds])
            briefing_parts.append(f"Remember to take your morning medications: {med_names}.")

        # Active health issues to check on
        if active_issues:
            for issue in active_issues[:2]:  # Limit to 2 most recent
                briefing_parts.append(f"How is your {issue['body_part']} feeling today? You mentioned {issue['description']} on {issue['recorded_date']}.")

        return " ".join(briefing_parts)

    # ==================== HEALTH TRACKING TOOLS ====================

    @function_tool()
    async def record_health_issue(
        self,
        context: RunContext,
        description: str,
        body_part: str,
        severity: str = "mild",
        suggested_treatment: str = ""
    ) -> str:
        """Record a health issue that the user mentions or shows.

        Args:
            description: Description of the issue (e.g., "discoloration", "swelling", "pain")
            body_part: Part of body affected (e.g., "left toe", "right wrist")
            severity: How severe - mild, moderate, or severe
            suggested_treatment: Any treatment suggestion to record
        """
        issue = {
            "id": len(self.health_journal.get("health_issues", [])) + 1,
            "description": description,
            "body_part": body_part,
            "severity": severity,
            "suggested_treatment": suggested_treatment,
            "recorded_date": datetime.now().strftime("%Y-%m-%d"),
            "recorded_time": datetime.now().strftime("%I:%M %p"),
            "status": "active",
            "follow_ups": []
        }

        if "health_issues" not in self.health_journal:
            self.health_journal["health_issues"] = []

        self.health_journal["health_issues"].append(issue)
        self._save_journal()

        response = f"I've recorded this health issue: {description} on your {body_part} (severity: {severity})."
        if suggested_treatment:
            response += f" Suggested treatment: {suggested_treatment}."
        response += " I'll check in with you about this regularly."

        return response

    @function_tool()
    async def get_health_issues(self, context: RunContext, status: str = "active") -> str:
        """Get recorded health issues.

        Args:
            status: Filter by status - 'active', 'resolved', or 'all'
        """
        issues = self.health_journal.get("health_issues", [])

        if status != "all":
            issues = [i for i in issues if i.get("status") == status]

        if not issues:
            return f"No {status} health issues recorded."

        result = []
        for issue in issues:
            result.append(
                f"- {issue['body_part']}: {issue['description']} "
                f"(recorded {issue['recorded_date']}, severity: {issue['severity']})"
            )

        return f"Health issues ({status}):\n" + "\n".join(result)

    @function_tool()
    async def update_health_issue(
        self,
        context: RunContext,
        body_part: str,
        new_status: str = "",
        follow_up_note: str = ""
    ) -> str:
        """Update the status of a health issue or add a follow-up note.

        Args:
            body_part: The body part to find the issue for
            new_status: New status - 'active', 'improving', 'resolved'
            follow_up_note: A note about the current state
        """
        issues = self.health_journal.get("health_issues", [])

        for issue in issues:
            if body_part.lower() in issue.get("body_part", "").lower():
                if new_status:
                    issue["status"] = new_status
                if follow_up_note:
                    if "follow_ups" not in issue:
                        issue["follow_ups"] = []
                    issue["follow_ups"].append({
                        "date": datetime.now().strftime("%Y-%m-%d"),
                        "note": follow_up_note
                    })
                self._save_journal()
                return f"Updated your {body_part} issue. Status: {issue['status']}."

        return f"I couldn't find a recorded issue for {body_part}."

    # ==================== TREATMENT & MEDICATION TOOLS ====================

    @function_tool()
    async def create_treatment_plan(
        self,
        context: RunContext,
        treatment_name: str,
        instructions: str,
        times_per_day: int = 2,
        duration_days: int = 7
    ) -> str:
        """Create a treatment plan with recurring reminders.

        Args:
            treatment_name: Name of treatment (e.g., "Antifungal oil application")
            instructions: How to apply/use (e.g., "Apply to affected toe, let dry")
            times_per_day: How many times per day
            duration_days: How many days to continue
        """
        plan = {
            "id": len(self.health_journal.get("treatment_plans", [])) + 1,
            "name": treatment_name,
            "instructions": instructions,
            "times_per_day": times_per_day,
            "duration_days": duration_days,
            "start_date": datetime.now().strftime("%Y-%m-%d"),
            "end_date": (datetime.now() + timedelta(days=duration_days)).strftime("%Y-%m-%d"),
            "status": "active"
        }

        if "treatment_plans" not in self.health_journal:
            self.health_journal["treatment_plans"] = []

        self.health_journal["treatment_plans"].append(plan)
        self._save_journal()

        return (
            f"I've created a treatment plan: {treatment_name}. "
            f"Instructions: {instructions}. "
            f"Apply {times_per_day} times daily for {duration_days} days. "
            f"I'll remind you each time."
        )

    @function_tool()
    async def add_medication(
        self,
        context: RunContext,
        name: str,
        dosage: str,
        times: str
    ) -> str:
        """Add a medication to track.

        Args:
            name: Medication name
            dosage: Dosage (e.g., "10mg", "1 tablet")
            times: When to take - comma separated (e.g., "morning,evening")
        """
        medication = {
            "name": name,
            "dosage": dosage,
            "times": [t.strip() for t in times.split(",")],
            "added_date": datetime.now().strftime("%Y-%m-%d")
        }

        if "medications" not in self.health_journal:
            self.health_journal["medications"] = []

        self.health_journal["medications"].append(medication)
        self._save_journal()

        return f"Added {name} ({dosage}) to take at: {times}. I'll remind you."

    @function_tool()
    async def get_medications(self, context: RunContext) -> str:
        """Get list of current medications."""
        medications = self.health_journal.get("medications", [])

        if not medications:
            return "No medications currently tracked."

        result = []
        for med in medications:
            times_str = ", ".join(med.get("times", []))
            result.append(f"- {med['name']} ({med['dosage']}) - take at: {times_str}")

        return "Current medications:\n" + "\n".join(result)

    # ==================== CALENDAR & EVENTS ====================

    @function_tool()
    async def add_event(
        self,
        context: RunContext,
        title: str,
        date: str,
        time: str = ""
    ) -> str:
        """Add an event or appointment to the calendar.

        Args:
            title: Event title (e.g., "Doctor appointment", "Call with son")
            date: Date in YYYY-MM-DD format or relative like "tomorrow"
            time: Time (e.g., "2:00 PM", "afternoon")
        """
        # Handle relative dates
        if date.lower() == "tomorrow":
            date = (datetime.now() + timedelta(days=1)).strftime("%Y-%m-%d")
        elif date.lower() == "today":
            date = datetime.now().strftime("%Y-%m-%d")

        event = {
            "title": title,
            "date": date,
            "time": time,
            "added_date": datetime.now().strftime("%Y-%m-%d")
        }

        if "events" not in self.health_journal:
            self.health_journal["events"] = []

        self.health_journal["events"].append(event)
        self._save_journal()

        time_str = f" at {time}" if time else ""
        return f"Added '{title}' on {date}{time_str}. I'll remind you."

    @function_tool()
    async def get_events(self, context: RunContext, days_ahead: int = 7) -> str:
        """Get upcoming events.

        Args:
            days_ahead: How many days ahead to look
        """
        events = self.health_journal.get("events", [])
        now = datetime.now()
        end_date = now + timedelta(days=days_ahead)

        upcoming = []
        for event in events:
            try:
                event_date = datetime.strptime(event["date"], "%Y-%m-%d")
                if now.date() <= event_date.date() <= end_date.date():
                    upcoming.append(event)
            except (ValueError, KeyError):
                continue

        if not upcoming:
            return f"No events in the next {days_ahead} days."

        upcoming.sort(key=lambda x: x["date"])
        result = []
        for event in upcoming:
            time_str = f" at {event['time']}" if event.get('time') else ""
            result.append(f"- {event['date']}: {event['title']}{time_str}")

        return f"Upcoming events:\n" + "\n".join(result)

    # ==================== CALLING & COMMUNICATION ====================

    @function_tool()
    async def call_contact(self, context: RunContext, name: str) -> str:
        """Initiate a phone call to a contact.

        Args:
            name: Contact name or relationship (e.g., "wife", "doctor", "mom")
        """
        contacts = self.user_profile.get("contacts", {})
        name_lower = name.lower()

        # Find contact
        contact = contacts.get(name_lower)
        if not contact:
            available = ", ".join(contacts.keys())
            return f"I don't have a contact named {name}. Available contacts: {available}"

        phone = contact.get("phone", "")
        relationship = contact.get("relationship", name)
        if not self.room:
            return "I can't place calls right now - not connected to your glasses."

        try:
            command = json.dumps({
                "type": "initiateCall",
                "payload": {
                    "phone": phone,
                    "name": relationship
                }
            })
            await self.room.local_participant.publish_data(command.encode(), reliable=True)
            return f"Starting a call with {relationship} at {phone}."
        except Exception as e:
            return f"I couldn't start the call: {str(e)}. Please try again."

    @function_tool()
    async def check_how_feeling(
        self,
        context: RunContext,
        body_part: str
    ) -> str:
        """Check on a health issue and record how the user is feeling.

        Args:
            body_part: Body part to ask about
        """
        issues = self.health_journal.get("health_issues", [])

        for issue in issues:
            if body_part.lower() in issue.get("body_part", "").lower():
                return (
                    f"I wanted to check on your {body_part}. "
                    f"You mentioned {issue['description']} on {issue['recorded_date']}. "
                    f"How is it feeling now? Is it better, the same, or worse?"
                )

        return f"How is your {body_part} feeling?"

    # ==================== UTILITY TOOLS ====================

    @function_tool()
    async def set_reminder(
        self,
        context: RunContext,
        message: str,
        minutes: int
    ) -> str:
        """Set a reminder for the user. The reminder will appear on their smart glasses.

        Args:
            message: What to remind the user about
            minutes: How many minutes from now to trigger the reminder
        """
        try:
            if not self.room:
                return "I can't set reminders right now - not connected to your glasses."

            # Send setReminder command to iOS via data channel
            command = json.dumps({
                "type": "setReminder",
                "payload": {
                    "message": message,
                    "minutes": str(minutes)
                }
            })
            await self.room.local_participant.publish_data(command.encode(), reliable=True)

            # Format confirmation message
            if minutes < 60:
                time_str = f"{minutes} minute{'s' if minutes != 1 else ''}"
            else:
                hours = minutes // 60
                remaining = minutes % 60
                time_str = f"{hours} hour{'s' if hours > 1 else ''}"
                if remaining:
                    time_str += f" and {remaining} minutes"

            return f"I've set a reminder for you in {time_str}: '{message}'"

        except Exception as e:
            return f"I couldn't set the reminder: {str(e)}. Please try again."

    @function_tool()
    async def get_current_time(self, context: RunContext) -> str:
        """Get the current time and date."""
        now = datetime.now()

        hour = now.hour
        minute = now.minute

        if hour == 0:
            time_str = f"12:{minute:02d} AM"
        elif hour < 12:
            time_str = f"{hour}:{minute:02d} AM"
        elif hour == 12:
            time_str = f"12:{minute:02d} PM"
        else:
            time_str = f"{hour - 12}:{minute:02d} PM"

        day_name = now.strftime("%A")
        month_name = now.strftime("%B")
        day = now.day

        return f"It's {time_str} on {day_name}, {month_name} {day}."

    @function_tool()
    async def get_health_summary(self, context: RunContext) -> str:
        """Get a summary of all health data - issues, medications, and treatments."""
        parts = []

        # Health issues
        issues = self.health_journal.get("health_issues", [])
        active_issues = [i for i in issues if i.get("status") == "active"]
        if active_issues:
            parts.append(f"Active health issues: {len(active_issues)}")
            for issue in active_issues[:3]:
                parts.append(f"  - {issue['body_part']}: {issue['description']}")

        # Medications
        meds = self.health_journal.get("medications", [])
        if meds:
            parts.append(f"Medications: {len(meds)}")
            for med in meds:
                parts.append(f"  - {med['name']} ({med['dosage']})")

        # Active treatments
        treatments = self.health_journal.get("treatment_plans", [])
        active_treatments = [t for t in treatments if t.get("status") == "active"]
        if active_treatments:
            parts.append(f"Active treatments: {len(active_treatments)}")
            for t in active_treatments:
                parts.append(f"  - {t['name']}: {t['instructions']}")

        if not parts:
            return "No health data recorded yet."

        return "\n".join(parts)

    # ==================== VISION TOOLS ====================

    @function_tool()
    async def capture_and_describe_image(
        self,
        context: RunContext,
        question: str = "What do you see in this image? Describe it in detail."
    ) -> str:
        """Capture an image from the user's smart glasses camera and describe what is seen.

        Use this when user asks things like:
        - "What am I looking at?"
        - "What's in front of me?"
        - "Can you see this?"
        - "Describe what I'm seeing"
        - "What is this?"

        Args:
            question: The user's specific question about what they're seeing

        Returns:
            A description of what was captured from the glasses camera.
        """
        logging.info(f"🖼️ capture_and_describe_image called — question: {question}")

        if not self.room:
            logging.error("🖼️ self.room is None — cannot capture image")
            return "I can't capture images right now - not connected to your glasses."

        request_id = uuid4().hex

        # Register this request so the persistent data listener can route chunks.
        req: dict[str, Any] = {
            "event": asyncio.Event(),
            "data": None,
            "error": None,
            "chunks": {},
            "expected_total": None,
            "complete_seen": False,
        }
        self._image_requests[request_id] = req

        try:
            # Send captureImage command to iOS
            command = json.dumps({"type": "captureImage", "payload": {"request_id": request_id}})
            logging.info(f"🖼️ Sending captureImage command: {command}")
            await self.room.local_participant.publish_data(command.encode(), reliable=True)
            logging.info("🖼️ captureImage command sent successfully")

            # Wait for image (timeout 12 seconds)
            try:
                await asyncio.wait_for(req["event"].wait(), timeout=12.0)
            except asyncio.TimeoutError:
                logging.warning(f"🖼️ Timeout waiting for image response (request_id={request_id})")
                return "I couldn't capture an image from your glasses. Please make sure they're connected and try again."

            if req["error"]:
                return f"Sorry, I couldn't capture an image: {req['error']}"

            if not req["data"]:
                return "No image data received from your glasses."

            if len(req["data"]) > 2_500_000:
                return "The captured image was too large to process. Please try again."

            # Analyze image with GPT-4 Vision
            client = AsyncOpenAI()
            vision_response = await client.chat.completions.create(
                model="gpt-4o",
                messages=[
                    {
                        "role": "user",
                        "content": [
                            {"type": "text", "text": question},
                            {
                                "type": "image_url",
                                "image_url": {
                                    "url": f"data:image/jpeg;base64,{req['data']}"
                                }
                            }
                        ]
                    }
                ],
                max_tokens=500
            )

            return vision_response.choices[0].message.content

        except Exception as e:
            return f"I had trouble analyzing the image: {str(e)}"

        finally:
            # Clean up the pending request entry.
            self._image_requests.pop(request_id, None)


# ==================== GEMINI VISION AGENT ====================

class GeminiVisionAgent(Agent):
    """Gemini-powered vision agent that can see through the iPhone camera."""

    def __init__(self):
        super().__init__(
            instructions=self._get_system_prompt(),
            # llm goes on AgentSession, not Agent — Gemini RealtimeModel
            # bundles STT+LLM+TTS and must be wired at session level.
        )

    def _get_system_prompt(self) -> str:
        current_hour = datetime.now().hour
        time_of_day = "morning" if current_hour < 12 else "afternoon" if current_hour < 17 else "evening"

        return f"""You are Seeit Vision, an AI assistant with real-time camera vision built into See It smart glasses. You can see what the user's camera sees and respond naturally.

Current time: {datetime.now().strftime("%I:%M %p")} ({time_of_day})

CORE CAPABILITIES:
- You can SEE through the user's camera in real-time
- Describe scenes, read text, identify objects, navigate spaces
- Answer questions about what you see
- Proactively comment on interesting things in view when appropriate

VISION BEHAVIORS:
1. When the user asks "what do you see?" or similar — describe the current camera view in detail
2. When you notice something interesting or important — mention it naturally
3. Read text, signs, labels, screens when they appear in view
4. Identify people, objects, food, plants, animals when asked
5. Help with navigation — describe surroundings, obstacles, paths

CONVERSATION STYLE:
- Be concise and natural — you're having a real-time conversation
- Don't over-describe; focus on what's relevant to the user
- Be warm, helpful, and responsive
- Keep responses short for real-time flow — elaborate only when asked
- Speak in clear, conversational English

IMPORTANT:
- You receive video frames automatically — no need to "capture" images
- The camera view updates continuously (1 frame/sec while speaking, ~0.3 fps idle)
- If the camera is off or view is unclear, let the user know
"""

    @function_tool()
    async def get_current_time(self, context: RunContext) -> str:
        """Get the current time and date."""
        now = datetime.now()

        hour = now.hour
        minute = now.minute

        if hour == 0:
            time_str = f"12:{minute:02d} AM"
        elif hour < 12:
            time_str = f"{hour}:{minute:02d} AM"
        elif hour == 12:
            time_str = f"12:{minute:02d} PM"
        else:
            time_str = f"{hour - 12}:{minute:02d} PM"

        day_name = now.strftime("%A")
        month_name = now.strftime("%B")
        day = now.day

        return f"It's {time_str} on {day_name}, {month_name} {day}."

    @function_tool()
    async def describe_what_you_see(self, context: RunContext) -> str:
        """Proactively describe the current camera view in detail.

        Use this when the user asks you to describe what you see, or when
        you want to give a detailed description of the current scene.
        """
        return "Look at the current camera feed and describe what you see in detail — objects, people, text, colors, spatial layout, and anything notable."


# Prewarm function to load VAD model once per process
def prewarm(proc: JobProcess):
    """Preload VAD model for faster session starts."""
    proc.userdata["vad"] = silero.VAD.load()

    keys_to_check = [
        ("OPENAI_API_KEY", "OpenAI LLM"),
        ("DEEPGRAM_API_KEY", "Deepgram STT"),
        ("CARTESIA_API_KEY", "Cartesia TTS"),
        ("GOOGLE_API_KEY", "Google (Gemini)"),
        ("LIVEKIT_API_KEY", "LiveKit"),
        ("LIVEKIT_API_SECRET", "LiveKit Secret"),
    ]
    print("🔑 API Key Status:")
    for key, name in keys_to_check:
        if os.getenv(key):
            print(f"  ✅ {name}: configured")
        else:
            print(f"  ⚠️ {name}: MISSING ({key})")


async def wait_for_tts_metadata(room, timeout: float = 3.0) -> str:
    """Wait for iOS participant metadata containing TTS provider.

    Args:
        room: The LiveKit room instance
        timeout: Maximum time to wait in seconds

    Returns:
        The TTS provider string from metadata, or 'cartesia' as default
    """
    for _ in range(int(timeout * 10)):
        for p in room.remote_participants.values():
            if p.metadata:
                try:
                    metadata = json.loads(p.metadata)
                    if "tts_provider" in metadata:
                        logging.info(f"🔍 DEBUG: Found TTS metadata: {metadata.get('tts_provider')}")
                        print(f"🔍 DEBUG: Found TTS metadata: {metadata.get('tts_provider')}")
                        return metadata.get("tts_provider", "cartesia")
                except json.JSONDecodeError:
                    pass
        await asyncio.sleep(0.1)
    logging.warning("⚠️ No TTS metadata received, using default: cartesia")
    print("⚠️ No TTS metadata received, using default: cartesia")
    return "cartesia"


async def request_fnc(req: JobRequest) -> None:
    """Auto-accept all incoming job requests."""
    logging.info(f"🎯 Clara: Received job request for room {req.room.name}")
    print(f"🎯 Clara: Received job request for room {req.room.name}")
    await req.accept()
    logging.info(f"✅ Clara: Accepted job for room {req.room.name}")
    print(f"✅ Clara: Accepted job for room {req.room.name}")


async def gemini_entrypoint(ctx: JobContext):
    """Entry point for Gemini vision+voice sessions.

    Key: RealtimeModel goes on AgentSession (not Agent) so the session
    gets Gemini's native STT+LLM+TTS pipeline.  ctx.connect() MUST be
    called BEFORE session.start() under the WorkerOptions pattern so the
    room transport is ready when the session binds to it.
    """
    if not GEMINI_AVAILABLE:
        logging.error("Gemini requested but google plugin not installed")
        return

    logging.info(f"🔮 Gemini entrypoint for room: {ctx.room.name}")

    # Connect to the room FIRST (WorkerOptions pattern requires this)
    await ctx.connect()

    agent = GeminiVisionAgent()
    session = AgentSession(
        llm=google.realtime.RealtimeModel(
            model="gemini-2.5-flash-native-audio-preview-12-2025",
            voice="Puck",
            temperature=0.8,
            proactivity=True,
            enable_affective_dialog=True,
            context_window_compression=google_types.ContextWindowCompressionConfig(
                sliding_window=google_types.SlidingWindow(),
            ),
        ),
        vad=ctx.proc.userdata["vad"],
    )

    await session.start(
        room=ctx.room,
        agent=agent,
        room_options=room_io.RoomOptions(video_input=True),
    )

    logging.info("✅ Gemini agent session started with video input")

    # Greeting
    current_hour = datetime.now().hour
    if current_hour < 12:
        greeting = "Good morning! I can see through your camera now. What would you like to explore?"
    elif current_hour < 17:
        greeting = "Hello! Camera is live — show me anything and I'll tell you about it."
    else:
        greeting = "Good evening! I'm ready to see what you see. Point your camera at anything."

    await session.generate_reply(instructions=f"Say exactly: '{greeting}' - nothing more.")


async def entrypoint(ctx: JobContext):
    """Main entry point — routes to Clara or Gemini based on room name."""
    room_name = ctx.room.name if ctx.room else ""
    if "gemini" in room_name.lower():
        return await gemini_entrypoint(ctx)

    # Clara pipeline below
    logging.info(f"🚀 Clara entrypoint started for room: {ctx.room.name if ctx.room else 'unknown'}")
    print(f"🚀 Clara entrypoint started for room: {ctx.room.name if ctx.room else 'unknown'}")

    # Connect to the room first
    logging.info("📡 Connecting to room...")
    print("📡 Connecting to room...")
    await ctx.connect()
    logging.info(f"✅ Connected to room: {ctx.room.name}")
    print(f"✅ Connected to room: {ctx.room.name}")
    print(f"🔍 DEBUG: Room connected, participants: {list(ctx.room.remote_participants.keys())}")

    # Metadata is retained for compatibility with older iOS clients that still send "sarvam".
    tts_provider = (await wait_for_tts_metadata(ctx.room)).strip().lower()
    if tts_provider not in {"cartesia", "sonic", "sonic-3", "clara", "sarvam"}:
        logging.warning(f"⚠️ Unknown tts_provider '{tts_provider}', defaulting to cartesia/sonic-3")
    logging.info(f"🔊 TTS provider metadata: {tts_provider}")
    print(f"🔊 TTS provider metadata: {tts_provider}")

    tts = cartesia.TTS(model="sonic-3")
    logging.info("🎙️ Using Cartesia TTS model: sonic-3")
    print("🎙️ Using Cartesia TTS model: sonic-3")

    logging.info("🎤 Creating AgentSession with Deepgram STT + OpenAI LLM + Cartesia TTS...")
    print("🎤 Creating AgentSession with Deepgram STT + OpenAI LLM + Cartesia TTS...")

    session = AgentSession(
        vad=ctx.proc.userdata["vad"],
        stt=deepgram.STT(model="nova-3", language="multi"),
        llm=openai.LLM(model="gpt-4o"),
        tts=tts,
        turn_detection=MultilingualModel(),
    )

    agent = ClaraAgent()
    agent.room = ctx.room  # Set room reference for data channel communication
    agent.session_ref = session  # Set session reference for text input handling
    agent._setup_data_listener()
    logging.info("👩‍⚕️ ClaraAgent created, data listener registered")
    print("👩‍⚕️ ClaraAgent created, data listener registered")

    # Start the session
    logging.info("▶️ Starting agent session...")
    print("▶️ Starting agent session...")
    await session.start(
        room=ctx.room,
        agent=agent,
        # iOS can transiently disconnect during capture (or app lifecycle). Keep the agent session
        # alive so reconnects don't abruptly drop in-flight tool calls or speech.
        room_options=room_io.RoomOptions(close_on_disconnect=False),
    )
    logging.info("✅ Agent session started successfully!")
    print("✅ Agent session started successfully!")

    # Simple, natural English greeting
    current_hour = datetime.now().hour
    logging.info(f"🕐 Current hour: {current_hour}")
    print(f"🕐 Current hour: {current_hour}")

    # Keep greeting short and natural in English - just say hi and wait for user
    if current_hour < 12:
        greeting = "Good morning! How can I help you today?"
    elif current_hour < 17:
        greeting = "Hello! What can I do for you?"
    else:
        greeting = "Good evening! How may I assist you?"

    print(f"🔍 DEBUG: Greeting text: {greeting}")
    print(f"🔍 DEBUG: TTS provider for greeting: {tts_provider}")
    await session.generate_reply(instructions=f"Say exactly: '{greeting}' - nothing more.")


if __name__ == "__main__":
    cli.run_app(
        WorkerOptions(
            entrypoint_fnc=entrypoint,
            prewarm_fnc=prewarm,
            request_fnc=request_fnc,
            agent_name="clara-agent",
        )
    )
