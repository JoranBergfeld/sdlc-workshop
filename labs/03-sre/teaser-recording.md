# Pre-recorded SRE loop teaser

## Purpose

Record a 60-90 second buffer video for the workshop intro. The live SRE loop is valuable but slow: expect 20-45 minutes wall-clock from broken deployment to alert auto-resolve. The teaser gives the audience the payoff before self-paced work begins.

## Recording setup

Use the same deployed reference app and the same `broken-priority-handler` incident used in Lab 03. Record after a full successful dry run so the issue, PR, deployment, and alert resolution are all real artifacts.

## 60-90 second shot list

1. 0-10s: show the failing endpoint returning HTTP 500.
2. 10-25s: show the Azure alert fired for the todo endpoint 5xx rate.
3. 25-40s: show the SRE Agent issue with summary, evidence/logs, suspected commit from `/version`, and proposed fix.
4. 40-60s: show the Copilot Cloud Agent PR restoring `PRIORITY_RANK[todo.priority.value]`.
5. 60-75s: show the merged PR and the fixed deployment's `/version` build SHA.
6. 75-90s: show `/todos?sort=priority` returning HTTP 200 and the alert resolved.

## Narration script

"The app is live, the priority sort endpoint is failing, Azure Monitor fires, SRE Agent investigates telemetry and the running build SHA from `/version`, it opens a GitHub issue, Copilot Cloud Agent turns the diagnosis into a PR, a human merges, CD redeploys, and the alert clears. The full loop takes 20-45 minutes, so this video is the compressed version."

## Storage note

Store the final video with the slide deck or workshop media share. Do not commit large video files to this repo unless the facilitator explicitly chooses to version media assets here.
