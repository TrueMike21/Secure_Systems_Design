# CEG4799 / CSI4539 – Final Project (Labs 4 & 5)

## Project Overview

Title: **From Captured Packets to a Proven Monitor**
Course: CEG 4799 / CSI 4539 – Secure Computer System Design
Team Size: 2 students
Weight: 20% of final grade

The project is divided into two phases:

- Phase 1 (5%): Network analysis, detection, filtering policy, and proven decision function
- Phase 2 (15%): SPARK policy monitor with auditing, rate limiting, proof, testing, and portability

The decision function developed in Phase 1 is reused directly in Phase 2.

---

# Required Technologies

## Network Component

- Docker / Docker Compose
- SEED VM
- Tcpdump
- Wireshark
- Scapy
- Snort
- iptables or nftables

## SPARK Component

- GNAT FSF
- Alire
- gprbuild
- GNATprove
- Ada / SPARK
- Python
- C

---

# Repository Structure

```text
project/
│
├── network/
│   ├── pcaps/
│   ├── filters/
│   ├── snort/
│   ├── firewall/
│   └── scripts/
│
├── monitor/
│   ├── gpr/
│   ├── src/
│   ├── tests/
│   ├── proof/
│   └── c_reference/
│
├── docs/
│   ├── requirement_sheets/
│   ├── matrix/
│   ├── reports/
│   └── final_report/
│
├── JOURNAL.md
├── README.md
└── projects_instructions.md
```

---

# Phase 1 – Network Security

## R1 – Capture and Filtering

Deliverables:

- Container lab operational
- Minimum 3 .pcap captures
- Different BPF filters:
  - protocol
  - host
  - subnet

For every capture:

- Identify OSI/TCP-IP layer
- Explain relevant headers
- Explain observed behavior

Evidence:

- .pcap files
- Annotated screenshots

---

## R2 – Course Scenarios

Perform the SEED scenarios.

For each scenario:

| Property Assumed | Observed Event | Countermeasure |
|------------------|---------------|----------------|
| ... | ... | ... |

Deliverables:

- One capture per scenario
- Completed analysis table

---

## R3 – Network Anomaly Investigation

Required process:

1. Identify symptom
2. Form hypothesis
3. Design discriminating test
4. Collect measurements
5. Interpret results
6. State limitations

Measurements may include:

- IP addresses
- timestamps
- counters
- protocol fields

---

## R4 – Detection Rule

Create a Snort rule.

Requirements:

- Trigger on malicious traffic
- No alert on legitimate traffic
- Explain whether:
  - signature-based
  - anomaly-based

Discuss:

- False positives
- False negatives

---

## R5 – Filtering Policy

Write the policy BEFORE writing firewall rules.

Required properties:

- Default deny
- Allow only specific services
- Session return traffic
- Explicit numbered policies

Compare:

- whitelist vs blacklist
- stateful vs stateless

Justify selection.

---

## R6 – Stateful Firewall Rules

Implement using:

- iptables
OR
- nftables

Requirements:

- Default deny
- Allow authorized NEW connections
- Allow ESTABLISHED, RELATED
- Log denied traffic

Every firewall rule must reference the policy property it implements.

Provide:

- Reload script
- Rule comments

---

## R7 – Proven Decision Function (SPARK)

Implement policy decision logic in SPARK.

Prove:

1. No runtime errors
2. Default deny policy

Evidence:

- GNATprove report
- Contracts
- Postconditions

---

## R8 – Policy Compliance Verification

Create at least 10 test packets.

For each packet compare:

- Expected policy decision
- Actual firewall decision

Provide:

- At least one discovered counter-example
- Correction
- Re-test results

---

# Phase 2 – Policy Monitor

## M1 – Input Validation

Reuse Lab 3 validator.

Requirements:

- Maximum length: 256 bytes
- Controlled character set
- Reject invalid requests before policy evaluation

---

## M2 – Whitelist and Access Control

Implement:

- Command whitelist
- Option whitelist
- Role-based access control (RBAC)

Use decision function from R7.

Policy must be proven through postconditions.

---

## M3 – Audit Queue

Implement circular buffer.

Requirements:

- Capacity: 256 entries
- Log ALL decisions
- No silent overflow

Document:

- Data structure
- Algorithm
- Overflow handling

---

## M4 – Rate Limiting

Requirement:

- 10 requests/second/client

Behavior:

- Refuse excess requests
- Record refusal in audit trail

---

## M5 – Formal Verification

Must achieve:

- 100% GNATprove obligations discharged
- Proof level 2

Restrictions:

- No dynamic allocation
- No_Allocators

Document:

- Assumptions
- Real counter-example discovered during development
- Fix applied

---

## M6 – Private State Package

Implement:

- Private Ada state
- Explicit initialization
- Public operations interface

Also provide:

- Equivalent C version
- Two simultaneous instances
- Refinement after policy change

---

## M7 – Test Harness

Languages:

- C
- Python

Requirements:

- Replay 30+ dangerous inputs
- Rejected and audited
- Stress audit queue
- Stress rate limiter

---

## M8 – Portability

Run on:

- Windows
- Linux

Compare:

- Build results
- Proof results
- Test results
- Proof times

Document required adjustments.

---

## M9 – Project Documentation

For every requirement:

- Requirement
- Contract/Invariant
- Test case
- Proof result
- Evidence

Also provide:

- Requirements matrix
- Timeline
- Role rotation
- Team decisions
- Conflict resolution
- Individual reports

---

# Demonstration Checklists

## Phase 1 Demo

Must show:

- T1 Capture and filtering
- T3 Snort detection
- T4 Default deny
- T5 Stateful return traffic
- T6 GNATprove execution
- T7 Counter-example before/after fix

---

## Phase 2 Demo

Must show:

1. Safe initialization
2. Valid requests
3. Dangerous inputs
4. Proof execution
5. Audit overflow and rate limiting
6. Windows/Linux portability

---

# Mandatory Deliverables

## Network

- Annotated pcaps
- Snort rule
- Filtering policy
- Firewall rules
- Loading scripts

## Monitor

- GPR projects
- Ada/SPARK source
- C implementation
- Test harnesses

## Documentation

- Final PDF report
- Requirement sheets
- Requirements/proofs matrix
- GNATprove reports
- JOURNAL.md

## Individual

- Individual assessment PDF

---

# Critical Rules

- Operate ONLY inside the course isolated environment.
- Default deny policy must be implemented and proven.
- Every denied action must be logged.
- Every cited capture must exist in the repository.
- Every requirement must have evidence.
- AI use must be declared.
- All results must be reproducible from README instructions.

---

# Success Checklist

- [ ] R1–R8 completed
- [ ] M1–M9 completed
- [ ] T1–T10 executed
- [ ] GNATprove reports included
- [ ] 30+ malicious inputs tested
- [ ] Windows and Linux validated
- [ ] Final report complete
- [ ] Requirement-to-proof matrix finished
- [ ] JOURNAL.md updated
- [ ] AI declaration included
- [ ] Repository reproducible from README