from flask import Flask, request, jsonify, render_template
from flask_cors import CORS
from datetime import datetime
import os, requests, random, json, re

# --- 1. SETUP & PATHS ---
BASE_DIR = os.path.dirname(os.path.abspath(__file__))

# Explicitly set the templates folder path so Flask finds it easily
app = Flask(__name__, template_folder=os.path.join(BASE_DIR, "templates"))
# Enhanced CORS for Flutter Web (Edge)
CORS(app, resources={r"/*": {
    "origins": "*",
    "methods": ["GET", "POST", "OPTIONS"],
    "allow_headers": ["Content-Type", "Authorization"]
}})

# --- 2. LOGGING FUNCTIONS ---
def log_full_chat(raw_msg, clean_msg, reply, tier=None):
    """Saves conversation history to chat_logs.txt for quality monitoring."""
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    log_path = os.path.join(BASE_DIR, "chat_logs.txt")
    
    with open(log_path, "a", encoding="utf-8") as log:
        log.write(
    f"[{timestamp}]\n"
    f"USER_RAW: {raw_msg}\n"
    f"USER_CLEAN: {clean_msg}\n"
    f"TIER: {tier}\n"
    f"BOT: {reply}\n\n"
)
        log.flush()
        os.fsync(log.fileno())
    print(f"DEBUG: Successfully wrote to {log_path}")

def log_ticket(user_id, sender, message):
    """
    Logs messages into a structured directory: tickets/YYYY/MM/DD/user_id.txt
    This structure automatically organizes tickets by Year, Month, and Day.
    """
    now = datetime.now()
    # Create directory structure: base/tickets/2023/10/26/
    dir_path = os.path.join(BASE_DIR, "tickets", now.strftime("%Y"), now.strftime("%m"), now.strftime("%d"))
    os.makedirs(dir_path, exist_ok=True)
    
    # Log file is specific to the user for that day
    file_path = os.path.join(dir_path, f"{user_id}.txt")
    timestamp = now.strftime("%H:%M:%S")
    with open(file_path, "a", encoding="utf-8") as f:
        f.write(f"[{timestamp}] {sender.upper()}: {message}\n")

# --- DAILY VISITOR TRACKING ---
daily_visitors = set()
current_tracking_date = datetime.now().strftime("%Y-%m-%d")

def load_todays_visitors():
    """Loads existing visitors for today from log to prevent duplicate counts on restart."""
    global daily_visitors, current_tracking_date
    log_path = os.path.join(BASE_DIR, "daily_visitor_counts.txt")
    if not os.path.exists(log_path):
        return
        
    current_tracking_date = datetime.now().strftime("%Y-%m-%d")
    daily_visitors.clear()
    
    try:
        with open(log_path, "r", encoding="utf-8") as f:
            for line in f:
                if f"DATE: {current_tracking_date}" in line:
                    # Format: DATE: YYYY-MM-DD | ... | USER_ID: xyz | ...
                    parts = line.split("|")
                    for p in parts:
                        if "USER_ID:" in p:
                            uid = p.split("USER_ID:")[1].strip()
                            daily_visitors.add(uid)
    except Exception as e:
        print(f"Error loading daily visitors: {e}")

# Initialize visitor history on startup
load_todays_visitors()

def track_daily_unique(user_id):
    global daily_visitors, current_tracking_date
    now_date = datetime.now().strftime("%Y-%m-%d")
    
    # Reset if new day
    if now_date != current_tracking_date:
        current_tracking_date = now_date
        daily_visitors.clear()
        
    if user_id not in daily_visitors:
        daily_visitors.add(user_id)
        log_path = os.path.join(BASE_DIR, "daily_visitor_counts.txt")
        timestamp = datetime.now().strftime("%H:%M:%S")
        try:
            with open(log_path, "a", encoding="utf-8") as f:
                # Log Date, Time, UserID, and the Cumulative Count for that day
                f.write(f"DATE: {now_date} | TIME: {timestamp} | USER_ID: {user_id} | DAILY_COUNT: {len(daily_visitors)}\n")
            print(f"DEBUG: Logged unique user for {now_date}: {user_id}")
        except Exception as e:
            print(f"Logging error: {e}")

# --- 3. DATA LOADING (Slang & KB) ---
try:
    with open(os.path.join(BASE_DIR, "slang.json"), "r", encoding="utf-8") as f:
        slang_data = json.load(f)
        if isinstance(slang_data, list):
            slang_map = {item["slang"]: item["normalized"] for item in slang_data}
        else:
            slang_map = slang_data
except Exception as e:
    print(f"Slang load error: {e}")
    slang_map = {"pls": "please", "pwd": "password", "acc": "account"}

def clean_slang(text):
    """Normalizes text based on the manual slang_map."""
    if not text: return ""
    # Remove punctuation
    clean_text = re.sub(r'[^\w\s]', '', text.lower())
    words = clean_text.split()
    # Replace word if in map, otherwise keep original
    cleaned_result = [slang_map.get(w, w) for w in words]
    return " ".join(cleaned_result)

# Load System Prompt
with open(os.path.join(BASE_DIR, "system.txt"), "r", encoding="utf-8") as f:
    system_prompt = f.read()

# Load Categories
with open(os.path.join(BASE_DIR, "categories.json"), "r", encoding="utf-8") as f:
    categories_data = json.load(f)

# Load Knowledge Base (Multi-line Version)
knowledge_base = []
kb_folder = os.path.join(BASE_DIR, "knowledge")
if os.path.exists(kb_folder):
    for filename in os.listdir(kb_folder):
        file_path = os.path.join(kb_folder, filename)
        if filename.endswith(".txt"):
            with open(file_path, "r", encoding="utf-8") as f:
                content = f.read()
                # Split by double pipes, but handle potential multiple entries per file
                # If your file only has ONE Q&A pair, use this:
                if "||" in content:
                    parts = content.split("||")
                    q_part = parts[0].strip().lower()
                    a_part = parts[1].strip()
                    knowledge_base.append({"question": q_part, "answer": a_part})
        elif filename.endswith(".json"):
            with open(file_path, "r", encoding="utf-8") as f:
                data = json.load(f)
                if isinstance(data, list): knowledge_base.extend(data)
# hard map for subcats
def get_kb_by_exact_phrase(query):
    # Convert 'how_to_pay_parking' to 'how to pay parking'
    query = query.lower().replace("_", " ").strip()

    for entry in knowledge_base:
        # Split by comma in case you have multiple triggers
        phrases = entry["question"].lower().split(',')
        for phrase in phrases:
            # Check if the query is inside the phrase or vice versa
            if phrase.strip() == query or query in phrase.strip():
                return entry["answer"]
    return None

# --- 4. SEARCH LOGIC ---
synonyms = {"pay":["payment","paid","paying"], "parking":["park","lot","bay"], "topup":["credit","balance","reload"]}

def expand_words(words):
    expanded = set(words)
    for w in words:
        if w in synonyms: expanded.update(synonyms[w])
    return expanded

def find_answer(user_input, fuzzy_threshold=0.55):
    query = user_input.lower().strip()
    u_words = set(query.split())
    
    best_match = None
    highest_strength = 0.0 

    for entry in knowledge_base:
        phrases = entry["question"].lower().split(',')
        
        for phrase in phrases:
            q_words = set(phrase.strip().split())
            if not q_words:
                continue
            
            matches = u_words.intersection(q_words)
            if not matches:
                continue

            precision = len(matches) / len(u_words)
            specificity = len(matches) / len(q_words)
            strength = (precision * 0.7) + (specificity * 0.3)

            if strength > highest_strength:
                highest_strength = strength
                best_match = entry["answer"]

    if highest_strength >= fuzzy_threshold:
        return best_match, highest_strength

    return None, highest_strength

# --- 5. OLLAMA & HISTORY ---
# Dictionary to store state per user_id
# Structure: { "user_123": { "history": [], "agent_mode": False, "pending_messages": [] } }
sessions = {}

# Global log for the dashboard (still shared so agent sees all chats)
full_conversation = []

# Track the last user who spoke in agent mode (so the agent replies to them)
last_active_user_id = None

def get_session(user_id):
    if user_id not in sessions:
        sessions[user_id] = {"history": [], "agent_mode": False, "pending_messages": []}
    return sessions[user_id]

def call_ollama(user_msg, history, system_prompt, kb_snippet=None):
    if kb_snippet:
        # Using "###" helps the AI see these as headers
        content = (
            f"{system_prompt}\n\n"
            "### DATA SOURCE (TRUST THIS):\n"
            f"{kb_snippet}\n\n"
            f"### USER REQUEST: {user_msg}\n\n"
            "INSTRUCTION: Answer the user request using only the DATA SOURCE provided. "
            "Be direct. If it's about EV charging, mention the QR code."
        )
    else:
        content = f"{system_prompt}\n\nUser is asking about: {user_msg}"
   

    messages = [{"role": "system", "content": content}]
    # Add history, but keep it very short to avoid confusing the AI
    messages += history[-3:] 
    
    # Note: We already put user_msg inside the 'system' content for strictness, 
    # but some models still want a final 'user' role message.
    messages.append({"role": "user", "content": user_msg})
    
    try:
        r = requests.post("http://localhost:11434/api/chat", 
                          json={"model": "qwen3:8b", "stream": False, "messages": messages}, timeout=60)
        return r.json().get("message", {}).get("content", "I'm here to help.")
    except Exception as e:
        print(f"DEBUG ERROR: {str(e)}")
        return "I'm having a technical hiccup!"

# --- 6. ROUTES ---
@app.route("/")
def index(): return render_template("index.html")

@app.route("/chat", methods=["GET", "POST"])
def chat():
    global full_conversation, last_active_user_id
    
    if request.method == "GET":
        return jsonify({
            "bot": "Hi, I'm Fleex! Please select a category or type a message to get started!",
            "categories": [{"key": k, "name": v["name"]} for k, v in categories_data.items()]
        })

    data = request.get_json(silent=True) or {}
    print("Incoming JSON:", data)
    
    # Get User ID or default to 'guest'
    user_id = data.get("user_id", "guest")
    
    # Track unique daily visitor (excludes repeats on same day)
    track_daily_unique(user_id)

    session = get_session(user_id)

    raw_user_msg = data.get("message", "").strip()
    cat_key = data.get("category")
    sub_key = data.get("subcategory")
    
    clean_msg = clean_slang(raw_user_msg)

    if raw_user_msg:
        log_ticket(user_id, "USER", raw_user_msg)

    if raw_user_msg.lower() == "/reset":
        session["history"] = []
        session["agent_mode"] = False
        return jsonify({
            "bot": "Memory reset.",
            "categories": [{"key": k, "name": v["name"]} for k, v in categories_data.items()]
        })

    # Handle Category Selection (shows subcategories)
    if cat_key in categories_data and not sub_key:
        subcats = categories_data[cat_key]["sub"]
        return jsonify({
            "bot": f"You selected **{categories_data[cat_key]['name']}**. Choose a topic:",
            "subcategories": [{"key": k, "name": k.replace("_", " ").title()} for k in subcats.keys()]
        })

    # Determine query text
    # If sub_key exists, we normalize it (e.g., "how_to_pay" -> "how to pay")
    query = sub_key.replace("_", " ").lower() if sub_key else clean_msg.lower()

    reply = None
    tier_used = None
    confidence = 0.0

    # --- AGENT MODE LOGIC ---
    # 1. Check if user is triggering the connection
    if raw_user_msg.lower() == "/connect_agent":
        session["agent_mode"] = True
        last_active_user_id = user_id
        reply = "You are now connected to a live agent. Please state your inquiry."
        log_ticket(user_id, "BOT", reply)
        # Log system event for dashboard
        full_conversation.append({"role": "system", "content": "--- USER JOINED ---", "user_id": user_id, "time": datetime.now().strftime("%H:%M:%S")})
        
        # Return immediate confirmation
        return jsonify({
            "user": raw_user_msg,
            "bot": reply,
            "categories": [],
            "handoff": False,
            "agent_mode": True
        })

    # 2. Check if user wants to disconnect
    if raw_user_msg.lower() == "/disconnect" or (sub_key and sub_key == "/disconnect"):
        session["agent_mode"] = False
        reply = "You're back with Fleex! How can I help you today?"
        log_ticket(user_id, "BOT", reply)
        full_conversation.append({"role": "system", "content": "--- USER DISCONNECTED ---", "user_id": user_id, "time": datetime.now().strftime("%H:%M:%S")})
        return jsonify({
            "user": raw_user_msg,
            "bot": reply,
            "categories": [{"key": k, "name": v["name"]} for k, v in categories_data.items()],
            "handoff": False,
            "agent_mode": False
        })

    # 3. If Agent Mode is active, silence the bot
    if session["agent_mode"]:
        last_active_user_id = user_id
        # Log user message for agent to see
        if raw_user_msg:
            print(f"DEBUG: Agent Mode - {user_id}: {raw_user_msg}")
            full_conversation.append({"role": "user", "content": raw_user_msg, "user_id": user_id, "time": datetime.now().strftime("%H:%M:%S")})
        return jsonify({
            "user": raw_user_msg,
            "bot": "", # Empty response means "wait for agent"
            "categories": [],
            "handoff": False,
            "agent_mode": True
        })

    # --- START ADDED CODE ---
    is_handoff = False
    # Keywords that trigger the "Connect to Agent" dialog
    handoff_keywords = ["human", "live agent", "customer service", "operator", "support person", "agent"]
    
    if any(k in query for k in handoff_keywords):
        reply = "I can connect you to a live agent. Would you like to proceed?"
        tier_used = "TIER 0 - Handoff Request"
        is_handoff = True
    # --- TIER 1: Direct Mapping ---
    if sub_key:
        val = categories_data.get(cat_key, {}).get("sub", {}).get(sub_key)
        if val and val.strip() != "":
            reply = val
            tier_used = "TIER 1 - Direct JSON Map"
        else:
            # Fallback to exact phrase match in KB
            reply = get_kb_by_exact_phrase(query)
            if reply:
                tier_used = "TIER 1 - KB Exact Match"

    # --- TIER 2: Strong KB Match (Fuzzy) ---
    # REMOVED: 'and not sub_key' so subcategories can use this
    if not reply:
        kb_answer, score = find_answer(query, fuzzy_threshold=0.55)
        if kb_answer:
            reply = kb_answer
            tier_used = "TIER 2 - Strong KB Match"
            confidence = score

    # --- TIER 3: Weak KB + LLM Assist ---
    if not reply:
        kb_answer, score = find_answer(query, fuzzy_threshold=0.35)
        if kb_answer:
            reply = call_ollama(query, session["history"], system_prompt, kb_snippet=kb_answer)
            tier_used = "TIER 3 - Weak KB + LLM Assist"
            confidence = score

    # --- TIER 4: Full LLM Fallback ---
    if not reply:
        reply = call_ollama(query, session["history"], system_prompt)
        tier_used = "TIER 4 - Full LLM Fallback"

    print(f"DEBUG: {tier_used} | Confidence: {confidence:.2f}")

    # Log and History
    log_full_chat(raw_user_msg, clean_msg, reply, tier_used)
    log_ticket(user_id, "BOT", reply)
    
    if query:
        session["history"].append({"role": "user", "content": query})
        session["history"].append({"role": "assistant", "content": reply})
        if len(session["history"]) > 20: session["history"] = session["history"][-20:]
        # Add to full conversation for the dashboard
        full_conversation.append({"role": "user", "content": raw_user_msg, "user_id": user_id, "time": datetime.now().strftime("%H:%M:%S")})
        full_conversation.append({"role": "bot", "content": reply, "user_id": user_id, "time": datetime.now().strftime("%H:%M:%S")})
        print(f"DEBUG: Conversation size: {len(full_conversation)}")

    return jsonify({
        "user": raw_user_msg,
        "bot": reply,
        "categories": [{"key": k, "name": v["name"]} for k, v in categories_data.items()] if not sub_key else None,
        "handoff": is_handoff,
        "agent_mode": session["agent_mode"]
    })

# --- AGENT DASHBOARD ROUTES ---

@app.route("/agent")
def agent_dashboard():
    """Renders the Agent UI."""
    # Don't send messages initially. The frontend will fetch users via AJAX.
    return render_template("agent.html")

@app.route("/agent/send", methods=["POST"])
def agent_send():
    global last_active_user_id
    """Agent sends a message to the App."""
    data = request.json
    msg = data.get("message")
    agent_name = data.get("agent_name", "Agent")
    # Prefer user_id from request, fallback to last active
    target_user = data.get("user_id") or last_active_user_id
    
    if msg:
        if msg == "/end" and target_user:
            sessions[target_user]["agent_mode"] = False
            # Clear assignment on end
            sessions[target_user]["assigned_agent"] = None
            sessions[target_user]["pending_messages"].append("The agent has ended the chat session.")
            log_ticket(target_user, "AGENT", "The agent has ended the chat session.")
            sessions[target_user]["pending_messages"].append("You're back with Fleex! How can I help you today?")
            full_conversation.append({"role": "system", "content": "--- CHAT ENDED ---", "user_id": target_user, "time": datetime.now().strftime("%H:%M:%S")})
            return jsonify({"status": "ended"})
        
        if target_user:
            sessions[target_user]["pending_messages"].append(msg)
            sessions[target_user]["assigned_agent"] = agent_name
            log_ticket(target_user, agent_name.upper(), msg)
            # Log it with user_id so it shows in that user's history
            full_conversation.append({"role": "agent", "content": msg, "user_id": target_user, "agent_name": agent_name, "time": datetime.now().strftime("%H:%M:%S")})
        else:
            full_conversation.append({"role": "agent", "content": msg, "agent_name": agent_name, "time": datetime.now().strftime("%H:%M:%S")})
        return jsonify({"status": "sent"})
    return jsonify({"status": "error"}), 400

@app.route("/poll", methods=["GET"])
def poll_messages():
    """Flutter app calls this to check for agent messages."""
    user_id = request.args.get("user_id", "guest")
    session = get_session(user_id)
    
    response = {
        "messages": [],
        "agent_mode": session["agent_mode"]
    }
    
    if session["pending_messages"]:
        # Return all pending messages and clear the queue
        response["messages"] = list(session["pending_messages"])
        session["pending_messages"].clear()
        
    return jsonify(response)

@app.route("/agent/history")
def get_history():
    """AJAX endpoint for the dashboard to auto-refresh."""
    user_filter = request.args.get("user_id")
    if user_filter:
        # Return only messages for this user
        filtered = [m for m in full_conversation if m.get("user_id") == user_filter]
        return jsonify(filtered)
    return jsonify(full_conversation)

@app.route("/agent/users")
def get_users():
    """Returns list of active users."""
    users_list = []
    for uid, data in sessions.items():
        users_list.append({
            "user_id": uid,
            "agent_mode": data.get("agent_mode", False),
            "assigned_agent": data.get("assigned_agent"),
            "msg_count": len(data.get("history", []))
        })
    return jsonify(users_list)

if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)