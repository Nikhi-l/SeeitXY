# Security Policy

## Supported Versions

| Version | Supported          |
| ------- | ------------------ |
| 1.x.x   | :white_check_mark: |

## Reporting a Vulnerability

We take security seriously. If you discover a security vulnerability, please report it responsibly.

### How to Report

1. **Do NOT** open a public GitHub issue for security vulnerabilities
2. Email security concerns to the project maintainers
3. Include detailed information about the vulnerability
4. Allow reasonable time for a response before public disclosure

### What to Include

- Description of the vulnerability
- Steps to reproduce
- Potential impact
- Suggested fix (if any)

### Response Timeline

- **Acknowledgment**: Within 48 hours
- **Initial Assessment**: Within 1 week
- **Resolution Timeline**: Varies based on severity

### Scope

The following are in scope for security reports:

- iOS application vulnerabilities
- Voice agent security issues
- SDK security flaws
- Authentication/authorization issues
- Data exposure risks

### Out of Scope

- Third-party dependencies (report to upstream)
- Social engineering attacks
- Physical security

## Security Best Practices

### For Users

- Keep your app updated to the latest version
- Do not share API keys or credentials
- Use strong, unique passwords
- Review app permissions regularly

### For Developers

- Never commit secrets to version control
- Use environment variables for sensitive configuration
- Follow secure coding guidelines
- Keep dependencies updated
- Review security advisories regularly

## Disclosure Policy

We follow a coordinated disclosure process:

1. Reporter submits vulnerability privately
2. We acknowledge and investigate
3. We develop and test a fix
4. We release the fix
5. We credit the reporter (if desired)
6. Public disclosure after patch is available
