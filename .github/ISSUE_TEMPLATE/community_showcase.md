---
name: Community Showcase Submission
about: Propose a project built on Veritoken for the community showcase
title: '[Showcase] '
labels: documentation
assignees: ''
---

<!--
Use this template to ask for a project to be listed in docs/community-showcase.md.
Do not include secret keys, seed phrases, API keys, or personal or KYC data.
Public contract IDs and account addresses are fine.
-->

## Project Name
<!-- The name to show in the Featured Integrations table. -->

## Short Description
<!-- One sentence on what the project does. This becomes the table's Description column. -->

## Links
<!-- At least one public link. Leave a line blank if it does not exist. -->
- Repository:
- Live demo or website:
- Documentation:

## Network
<!-- Check every network the project runs on. -->
- [ ] Mainnet
- [ ] Testnet
- [ ] Futurenet
- [ ] Local / standalone only

Deployed contract IDs (optional, public IDs only):

## Asset Type
<!-- Which Veritoken asset contract(s) does the project use or extend? -->
- [ ] `rwa-token` (generic RWA)
- [ ] `invoice-token`
- [ ] `property-token`
- [ ] `carbon-credit-token`
- [ ] New asset type built on the kit (describe):

## Compliance Model
<!-- How are transfers restricted? -->
- [ ] Uses `kyc-registry` and `compliance-engine` unchanged
- [ ] Uses custom `ComplianceRules` (describe):
- [ ] Uses its own KYC / compliance layer (describe):
- [ ] No compliance checks (demo or test project only)

Who acts as KYC verifier (role, not personal name):

## Security Caveats
<!-- Be honest: a showcase listing is not an endorsement or an audit. -->
- Audit status: <!-- e.g. not audited / audited by <firm>, <date> / internal review only -->
- Modified Veritoken contracts? <!-- yes / no; if yes, which ones -->
- Known limitations or open security issues:
- Is the project experimental or not for production use? <!-- yes / no -->

## Maintainer
- GitHub handle:
- Contact for security reports: <!-- e.g. a SECURITY.md link or security email for the project -->

## Checklist
- [ ] The project is public and the links above work.
- [ ] I have read [docs/community-showcase.md](https://github.com/abore9769/Veritoken/blob/main/docs/community-showcase.md).
- [ ] No secrets, private keys, or personal/KYC data are included in this issue.
- [ ] I understand maintainers may decline or remove a listing, and that a listing is not an audit or endorsement.
