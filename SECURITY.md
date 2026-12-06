# Security policy

This action downloads the Jarsight binary, checks its checksum (and, if
enabled, its build provenance), runs it on an APK and can upload the results
to GitHub code scanning. It runs inside your workflows, so reports of
security problems in it are very welcome.

## Reporting a vulnerability

**Please do not open a public issue.** Report it privately through GitHub's
private vulnerability reporting: on the repository page, open the
**Security** tab and choose **Report a vulnerability**.

Please include the action version (tag or commit), the runner operating
system, what an attacker can achieve and under which conditions, and steps
to reproduce.

The action is maintained by volunteers. We aim to acknowledge reports within
7 days and to agree on a disclosure date with you, normally within 90 days of
the report. Reporters are credited in the advisory unless they prefer
otherwise.

## Scope

In scope, for example:

- the action installing a binary that does not match the release checksums
  or attestation, or skipping those checks;
- inputs (file paths, rule IDs, versions...) that inject commands into the
  workflow;
- the action leaking the token it receives, or using more permissions than
  it documents.

Vulnerabilities in the Jarsight scanner itself, for example a crafted APK
that crashes it, belong to
[jarsight/jarsight](https://github.com/jarsight/jarsight/security/policy).

## Supported versions

Only the latest `v1` release receives security fixes. Pin the action to a
full commit SHA, or to a `v1.x.y` tag, to control when you update.
