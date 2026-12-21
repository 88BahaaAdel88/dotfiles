#!/usr/bin/python3
import requests


def main():
    # Public contest listings require no account credentials.
    response = requests.get("https://codeforces.com/api/contest.list", timeout=5)
    response.raise_for_status()
    data = response.json()
    next = 0
    if (data["status"] == "FAILED"):
        print("...")
        return
    for contest in data['result']:
        if (contest["phase"] == "BEFORE"):
            next = -contest["relativeTimeSeconds"]
        elif (contest["phase"] == "CODING"):
            remain = contest["durationSeconds"]-contest["relativeTimeSeconds"]
            if (remain/(60*60) > 10):
                continue
            print(f"{int(remain/(60*60)):02d}:{int(remain%(60*60)/60):02d}")
            return
    print(f"{int(next/(60*60*24)):02d}:"
          f"{int(next%(60*60*24)/(60*60)):02d}:"
          f"{int(next%(60*60)/60):02d}")


try:
    main()
except (requests.RequestException, ValueError, KeyError, TypeError):
    print("**:**")
