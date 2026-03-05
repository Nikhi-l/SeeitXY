# Contributing to SeeitRed

Thank you for your interest in contributing to SeeitRed! This document provides guidelines for contributing to the project.

## How to Contribute

### Reporting Bugs

1. Check existing issues to avoid duplicates
2. Use the bug report template
3. Include reproduction steps, expected vs actual behavior
4. Attach relevant logs or screenshots

### Suggesting Features

1. Check existing feature requests
2. Use the feature request template
3. Describe the use case and expected behavior
4. Consider how it fits the project goals

### Code Contributions

1. Fork the repository
2. Create a feature branch: `git checkout -b feature/my-feature`
3. Make your changes
4. Run tests and linting
5. Submit a pull request

## Development Setup

### iOS App

```bash
cd apps/ios
pod install
open SeeitRed.xcworkspace
```

### Voice Agent

```bash
cd agents/clara
python -m venv venv
source venv/bin/activate
pip install -r requirements.txt
pip install -r requirements-dev.txt  # Development dependencies
```

### Design System

```bash
cd apps/design-system
npm install
npm run dev
```

## Code Style

### Swift (iOS)

- Follow Swift API Design Guidelines
- Use SwiftLint for consistent formatting
- Prefer descriptive variable names
- Document public APIs with doc comments

### Python (Agent)

- Follow PEP 8 style guide
- Use type hints for function signatures
- Format with Black, lint with Ruff
- Write docstrings for modules and functions

### TypeScript/React (Design System)

- Follow ESLint + Prettier configuration
- Use functional components with hooks
- Prefer named exports
- Document component props with JSDoc

## Commit Messages

Follow conventional commit format:

```
type(scope): description

[optional body]

[optional footer]
```

### Types

- `feat`: New feature
- `fix`: Bug fix
- `docs`: Documentation changes
- `style`: Code style changes (formatting, etc.)
- `refactor`: Code refactoring
- `test`: Adding or updating tests
- `chore`: Maintenance tasks

### Examples

```
feat(ios): add medication reminder notifications
fix(agent): resolve audio dropout on long sessions
docs: update SDK integration guide
chore(deps): update LiveKit to 2.1.0
```

## Pull Request Process

1. **Title**: Use conventional commit format
2. **Description**: Explain what and why, not how
3. **Tests**: Include tests for new features
4. **Documentation**: Update docs if behavior changes
5. **Review**: Address all feedback before merging

### PR Checklist

- [ ] Code follows project style guidelines
- [ ] Self-review completed
- [ ] Tests pass locally
- [ ] Documentation updated (if needed)
- [ ] No merge conflicts

## Branch Strategy

| Branch | Purpose |
|--------|---------|
| `main` | Production-ready code |
| `develop` | Integration branch |
| `feature/*` | New features |
| `fix/*` | Bug fixes |
| `release/*` | Release preparation |

## Getting Help

- Read existing documentation in `docs/`
- Search closed issues for similar problems
- Ask questions in pull requests
- Be patient and respectful

## Code of Conduct

Please read and follow our [Code of Conduct](CODE_OF_CONDUCT.md).
