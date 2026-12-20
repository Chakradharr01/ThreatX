# 🛡️ ThreatX — Phishing & Scam Analyzer

ThreatX is a security-focused application designed to help users identify phishing messages, online scams, and suspicious URLs before interacting with them.

## 🚨 Problem Statement

Phishing attacks, fraudulent messages, and malicious URLs are common cybersecurity threats. Users often struggle to recognize suspicious content, which can lead to stolen credentials, financial losses, and compromised accounts.

## 💡 Our Solution

ThreatX analyzes suspicious messages and URLs, evaluates potential threats, generates a risk score, and provides understandable security recommendations to help users make safer decisions online.

## ✨ Features

- 📩 **Scam Message Analysis** — Detect suspicious language and phishing indicators in messages.
- 🔗 **URL Security Analysis** — Scan submitted URLs using VirusTotal threat intelligence.
- 📊 **Risk Score** — Evaluate potential threat severity on a 0–100 scale.
- 🚦 **Threat Verdict** — Display risk classifications and scan results.
- 📝 **Explainable Results** — Show reasons behind detected risks.
- 🛡️ **Security Recommendations** — Suggest precautions based on the analysis.
- ⚡ **Interactive Web Interface** — Analyze messages and URLs through a Flutter-based application.

## 🏗️ Tech Stack

| Component | Technology |
|---|---|
| Frontend | Flutter Web, Dart |
| Backend | Dart, Serverpod 4.2 |
| API Communication | Serverpod Client |
| Threat Intelligence | VirusTotal API |
| Workflow Automation | n8n |
| Cloud Backend | Serverpod Cloud |
| Version Control | Git & GitHub |

## 🔄 Workflow

1. User submits a suspicious message or URL.
2. ThreatX receives the input through its frontend.
3. Backend validates and analyzes the submitted content.
4. Message analysis evaluates suspicious patterns and indicators.
5. URL analysis requests threat intelligence from VirusTotal.
6. The system generates a risk score, verdict, and supporting information.
7. Results and security recommendations are displayed to the user.

## 🌐 Project Links

- **GitHub Repository:** https://github.com/Chakradharr01/ThreatX
- **Live Application:** https://threatx.serverpod.space/

## 👥 Team

Developed by a team of 3 members for **YUGMORA 2026 Hackathon** at CMR Technical Campus, Hyderabad.

## ⚠️ Disclaimer

ThreatX is an assistance tool for identifying potential online threats. A low-risk score or absence of detections does not guarantee that a message or URL is safe. Always verify suspicious content before interacting with it.

---
*Building a safer digital world with ThreatX.* 🔐
