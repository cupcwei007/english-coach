#!/usr/bin/env python3
"""Push English Coach to a new GitHub repository. Uses device flow auth."""

import http.client
import json
import time
import os
import subprocess

GITHUB_CLIENT_ID = "178c6fc778ccc68e1d6a"
REPO_NAME = "english-coach"
REPO_DESC = "AI-powered English speaking practice app"
REPO_PRIVATE = False
WORK_DIR = "/Users/cwei/Documents/ai.project/english-coach"


def api_post(host, path, data):
    conn = http.client.HTTPSConnection(host, timeout=15)
    body = json.dumps(data).encode()
    headers = {
        "Accept": "application/json",
        "Content-Type": "application/json",
        "User-Agent": "english-coach-setup",
    }
    conn.request("POST", path, body=body, headers=headers)
    resp = conn.getresponse()
    result = json.loads(resp.read().decode())
    conn.close()
    return result


def api_get(host, path, token):
    conn = http.client.HTTPSConnection(host, timeout=15)
    headers = {
        "Accept": "application/vnd.github+json",
        "Authorization": f"Bearer {token}",
        "User-Agent": "english-coach-setup",
    }
    conn.request("GET", path, headers=headers)
    resp = conn.getresponse()
    result = json.loads(resp.read().decode())
    conn.close()
    return result, resp.status


def api_post_auth(host, path, token, data):
    conn = http.client.HTTPSConnection(host, timeout=15)
    body = json.dumps(data).encode()
    headers = {
        "Accept": "application/vnd.github+json",
        "Authorization": f"Bearer {token}",
        "Content-Type": "application/json",
        "User-Agent": "english-coach-setup",
    }
    conn.request("POST", path, body=body, headers=headers)
    resp = conn.getresponse()
    result = json.loads(resp.read().decode())
    conn.close()
    return result, resp.status


def main():
    os.chdir(WORK_DIR)

    print("Step 1: Requesting GitHub device authorization...")
    try:
        auth_resp = api_post("github.com", "/login/device/code", {
            "client_id": GITHUB_CLIENT_ID,
            "scope": "repo",
        })
    except Exception as e:
        print(f"Error contacting GitHub: {e}")
        return

    if "error" in auth_resp:
        print(f"GitHub auth error: {auth_resp}")
        return

    print()
    print("Please open this URL in your browser:")
    print(f"  {auth_resp['verification_uri']}")
    print()
    print(f"Enter this code: {auth_resp['user_code']}")
    print()

    device_code = auth_resp["device_code"]
    interval = int(auth_resp.get("interval", 5))

    token = None
    for attempt in range(30):
        time.sleep(interval)
        try:
            poll_resp = api_post("github.com", "/login/oauth/access_token", {
                "client_id": GITHUB_CLIENT_ID,
                "device_code": device_code,
                "grant_type": "urn:ietf:params:oauth:grant-type:device_code",
            })
        except Exception as e:
            print(f"  Poll error: {e}")
            continue

        if "access_token" in poll_resp:
            token = poll_resp["access_token"]
            break
        if poll_resp.get("error") == "authorization_pending":
            print(f"  Waiting for you to authorize... ({attempt+1}/30)")
        elif poll_resp.get("error") == "slow_down":
            interval += 5
            print("  Slowing down...")
        else:
            print(f"  Error: {poll_resp}")
            return

    if not token:
        print("Timed out waiting for authorization. Please try again.")
        return

    print("Authorization successful!")

    print(f"\nStep 2: Creating GitHub repository '{REPO_NAME}'...")
    create_data, status = api_post_auth(
        "api.github.com", "/user/repos", token, {
            "name": REPO_NAME,
            "description": REPO_DESC,
            "private": REPO_PRIVATE,
            "has_issues": True,
            "has_projects": False,
            "has_wiki": False,
        }
    )

    if status == 422 and create_data.get("errors"):
        print("Repository already exists, continuing...")
    elif status >= 400:
        print(f"Failed to create repo: {create_data}")
        return
    else:
        print(f"Repository created: {create_data.get('html_url')}")

    print(f"\nStep 3: Configuring git remote...")
    user = api_get("api.github.com", "/user", token)[0]["login"]
    remote_url = f"https://x-access-token:{token}@github.com/{user}/{REPO_NAME}.git"

    subprocess.run(["git", "remote", "remove", "origin"], capture_output=True)
    subprocess.run(["git", "remote", "add", "origin", remote_url], check=True)

    print(f"\nStep 4: Pushing all code to GitHub...")
    result = subprocess.run(["git", "push", "-u", "origin", "main"], capture_output=True, text=True)
    if result.returncode == 0:
        print(f"\nDone! Your code is now on GitHub:")
        print(f"  https://github.com/{user}/{REPO_NAME}")
    else:
        # If push failed, set up password-based remote and retry
        password_url = f"https://github.com/{user}/{REPO_NAME}.git"
        subprocess.run(["git", "remote", "remove", "origin"], capture_output=True)
        subprocess.run(["git", "remote", "add", "origin", password_url], check=True)
        print(f"\nAlmost done! Run this final command in your terminal:")
        print(f"  cd {WORK_DIR} && git push -u origin main")
        print(f"\n(You'll be prompted for your GitHub username and password/token)")


if __name__ == "__main__":
    main()
