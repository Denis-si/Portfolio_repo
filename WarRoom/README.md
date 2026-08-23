# AWS Cloud Threat Containment & Incident Response Protocol

## Overview
This repository demonstrates an active threat containment protocol executed in an Amazon Web Services (AWS) enterprise environment to neutralize a compromised EC2 instance communicating with a command-and-control (C2) server. The procedure enforces immediate two-phase containment—severing external network connectivity while neutralizing stolen identity credentials without destroying volatile system memory required for forensic analysis.

## Key Technologies & Frameworks
* **AWS Services:** EC2, IAM, Security Groups, GuardDuty, CloudTrail
* **Policy Architecture:** JSON, AWS IAM Explicit Deny Policy Engineering
* **Security Practices:** Digital Forensics & Incident Response (DFIR), Network Quarantine, Least Privilege Access Enforcement
* **NIST CSF Alignment:** Detect, Protect, Respond

## Incident Response Workflow
1. **Detection & Triage:** Threat identified via Amazon GuardDuty finding pointing to suspicious outbound network connections on `Web-Prod-01`.
2. **Phase 1: Network Quarantine:** Disconnected all inbound and outbound traffic by detaching existing security groups and attaching a zero-rule quarantine group (`IR-Total-Lockdown`).
3. **Phase 2: Identity Quarantine:** Applied an explicit `DenyAll` IAM boundary policy (`IR-Quarantine-Explicit-Deny`) to freeze compromised role credentials while preserving server runtime state for memory analysis.