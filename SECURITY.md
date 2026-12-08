# Security Policy

## Reporting a vulnerability

Please do not open a public GitHub issue for security findings.

Report vulnerabilities in this repository or in the published `doitintl/doit/azure`
Terraform module to **vulnerability-report@doit.com**. Reports are handled under DoiT's
[Vulnerability Reward Program](https://help.doit.com/docs/vendor-information/bug-bounty-program),
which also defines scope, eligibility, and the disclosure rules that apply to every report.

A useful report includes:

- the affected file, module, or resource and the version or commit you tested against
- a description of the impact and the conditions needed to reach it
- steps or a minimal proof of concept that demonstrates the issue

We acknowledge reports as quickly as we can, keep you updated while we work on a fix, and are
happy to credit you by name in the release notes once the fix ships, if you would like that.

## Scope notes for this project

This repository contains Terraform modules that provision Azure and Microsoft Entra resources
using the operator's own credentials. Findings that require the operator's own Azure/Entra
credentials and stay within that identity's permissions are generally treated as hardening
issues rather than vulnerabilities, but we still want to hear about them. Findings in the
DoiT API or Console itself should be reported through the same address.

## Supported versions

Only the latest release published to the Terraform Registry receives security fixes. Please
upgrade to the current version before reporting.
