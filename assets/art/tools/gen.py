import os, sys, json, base64, urllib.request
# usage: gen.py <out.png> <prompt>   (key and base URL come from the environment, never printed or stored)
out, prompt = sys.argv[1], sys.argv[2]
base = os.environ.get("ANTHROPIC_BASE_URL", "").rstrip("/")
key = os.environ.get("ANTHROPIC_AUTH_TOKEN", "")
if not base or not key:
    print("ERROR: environment variables for the image API are not set"); sys.exit(2)
req = urllib.request.Request(base + "/v1/images/generations",
    data=json.dumps({"model": "jam-image", "prompt": prompt}).encode(),
    headers={"Authorization": "Bearer " + key, "Content-Type": "application/json"})
try:
    resp = json.load(urllib.request.urlopen(req, timeout=180))
except Exception as e:
    body = getattr(e, "read", lambda: b"")().decode(errors="replace")[:600]
    print("ERROR:", type(e).__name__, body); sys.exit(1)
data = resp.get("data")
if not data or not data[0].get("b64_json"):
    print("ERROR: no image in response:", json.dumps(resp)[:600]); sys.exit(1)
open(out, "wb").write(base64.b64decode(data[0]["b64_json"]))
print("saved", out)
