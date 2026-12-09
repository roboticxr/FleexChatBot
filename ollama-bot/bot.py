import os
import requests
import time
import random
import textwrap


# --- Load system prompt ---
with open("system.txt", "r", encoding="utf-8") as f:
    system_prompt = f.read()

# --- Load local KB ---
knowledge_base = []
kb_folder = "knowledge"

for filename in os.listdir(kb_folder):
    if filename.endswith(".txt"):
        with open(os.path.join(kb_folder, filename), "r", encoding="utf-8") as f:
            for line in f:
                if "||" in line:
                    question, answer = line.strip().split("||")
                    knowledge_base.append({"question": question.strip(), "answer": answer.strip()})

# --- Keyword expansion for KB ---
synonyms = {
    "pay": ["payment", "paid", "paying"],
    "parking": ["park", "lot", "bay"],
    "topup": ["credit", "balance", "reload"]
}



def expand_words(words):
    expanded = set(words)
    for word in words:
        if word in synonyms:
            expanded.update(synonyms[word])
    return expanded

# --- KB lookup ---
def find_answer(user_input):
    user_words = expand_words(set(user_input.lower().split()))
    best_match = None
    best_score = 0
    for entry in knowledge_base:
        question_words = expand_words(set(entry["question"].lower().split()))
        score = len(user_words & question_words)
        if score > best_score:
            best_score = score
            best_match = entry["answer"]
    if best_score > 0:
        return best_match
    return None

# --- Typing simulation ---
def simulate_typing(text, max_chunk=100, delay=0.3):
    chunks = textwrap.wrap(text, max_chunk)
    for chunk in chunks:
        print(chunk)
        time.sleep(delay)

def human_pause(min_sec=0.5, max_sec=1.2):
    time.sleep(random.uniform(min_sec, max_sec))

# --- Random acknowledgments ---
acknowledgments = ["Got it!", "Understood.", "Noted.", "Sure thing!", "Ah, I see."]
def random_ack():
    return random.choice(acknowledgments)

# --- Memory setup ---
history = []

# --- Greetings safety check ---
greetings = ["hi", "hello", "hey", "good morning", "good afternoon"]
def find_greeting(user_input):
    if user_input.lower() in greetings:
        return random.choice([
            "Hi there! How can I help you today?",
            "Hello! Need any help with your parking?",
            "Hey! What can I do for you?"
        ])
    return None

# --- Call Ollama ---
def call_ollama(user, history, system_prompt, kb_snippet=None):
    history.append({"role": "user", "content": user})
    messages = [{"role": "system", "content": system_prompt}]
    if kb_snippet:
        messages.append({"role": "system", "content": kb_snippet})
    messages += history

    try:
        resp = requests.post(
            "http://localhost:11434/api/chat",
            json={"model": "llama3", "stream": False, "messages": messages, "temperature": 0.8}
        )
        data = resp.json()
        if "message" in data and "content" in data["message"]:
            reply = data["message"]["content"]
        elif "response" in data:
            reply = data["response"]
        else:
            reply = None
    except Exception as e:
        reply = f"Error contacting Ollama: {e}"

    return reply

# --- Main chat loop ---
while True:
    user = input("You: ").strip()
    if user.lower() == "/reset":
        history = []
        print("Bot memory reset.")
        continue

    # --- Step 0: Check greetings first ---
    greet_answer = find_greeting(user)
    if greet_answer:
        print("Bot:", greet_answer)
        history.append({"role": "assistant", "content": greet_answer})
        continue

    # --- Step 1: Prepare KB snippet for Ollama ---
    kb_snippet = "Quick KB reference:\n" + "\n".join(
        [f"- {entry['question']}" for entry in knowledge_base[:10]]
    ) if knowledge_base else None

    # --- Step 2: Call Ollama first ---
    reply = call_ollama(user, history, system_prompt, kb_snippet=kb_snippet)

    # --- Step 3: KB fallback if Ollama fails ---
    if not reply or reply.lower() in ["sorry, i didn't get that.", "i don't know."]:
        kb_answer = find_answer(user)
        if kb_answer:
            reply = f"{random_ack()} {kb_answer}"
        else:
            reply = "Sorry, I didn't get that. Could you clarify a bit?"

    # --- Step 4: Simulate typing ---
    print("Bot is typing...")
    human_pause()
    simulate_typing(reply, max_chunk=120, delay=0.3)

    # --- Step 5: Update memory ---
    history.append({"role": "assistant", "content": reply})
    if len(history) > 20:
        history = history[-20:]
