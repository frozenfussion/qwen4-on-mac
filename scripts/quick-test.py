#!/usr/bin/env python3
"""Send one chat request to the local llama-server and print the answer + speed."""
import json, sys, time, urllib.request
prompt = sys.argv[1] if len(sys.argv) > 1 else "In two sentences, what is a mixture-of-experts model?"
think = (sys.argv[2] if len(sys.argv) > 2 else "on") != "off"
body = {"model": "qwen4-35b-a3b", "messages": [{"role": "user", "content": prompt}], "max_tokens": 4096}
if not think:
    body.update({"chat_template_kwargs": {"enable_thinking": False}, "temperature": 0.7, "top_p": 0.8, "presence_penalty": 1.5})
t = time.time()
req = urllib.request.Request("http://127.0.0.1:9931/v1/chat/completions", json.dumps(body).encode(), {"Content-Type": "application/json"})
r = json.load(urllib.request.urlopen(req, timeout=900))
m = r["choices"][0]["message"]; tm = r.get("timings", {})
print("THINKING:", (m.get("reasoning_content") or "")[:400].replace("\n", " "), "..." if m.get("reasoning_content") else "")
print("ANSWER:", m.get("content"))
print(f"prompt {tm.get('prompt_n')} tok @ {tm.get('prompt_per_second', 0):.1f} tok/s | output {tm.get('predicted_n')} tok @ {tm.get('predicted_per_second', 0):.1f} tok/s | wall {time.time()-t:.1f}s | thinking={'on' if think else 'off'}")
