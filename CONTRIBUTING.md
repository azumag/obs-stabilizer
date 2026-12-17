# Contributing to OBS Stabilizer Plugin

Thank you for your interest in contributing to the OBS Stabilizer Plugin! This document provides guidelines for contributing to the project.

## Getting Started

1. Fork the repository
2. Clone your fork: `git clone https://github.com/YOUR_USERNAME/obs-stabilizer.git`
3. Create a new branch: `git checkout -b feature/your-feature-name`
4. Make your changes
5. Submit a pull request

## Development Setup

### Prerequisites

The dependencies are listed once, in [README.md](README.md#requirements), with
the install commands for each platform under
[Building from source](README.md#building-from-source). The
[Developer Guide](docs/DEVELOPER_GUIDE.md#development-setup) covers the OBS
development files that plugin builds need, `-DBUILD_STANDALONE=ON` builds
without OBS, and build troubleshooting.

### Building and Testing

```bash
cmake -S . -B build
cmake --build build
./build/stabilizer_tests
```

See [Testing](docs/DEVELOPER_GUIDE.md#testing) for focused test runs.

## Code Style

- Follow modern C++17/20 best practices
- Use RAII and smart pointers
- Maintain const correctness
- Follow OBS Studio coding guidelines
- Keep line length under 100 characters

## Testing

- Write unit tests for new functionality
- Ensure all tests pass before submitting PR
- Test on multiple platforms if possible
- Include performance impact analysis for algorithm changes

## Pull Request Process

1. Update documentation for any API changes
2. Add tests for new features
3. Ensure CI passes on all platforms
4. Request review from maintainers
5. Address review feedback promptly

## Reporting Issues

- Use issue templates
- Provide detailed reproduction steps
- Include system information
- Attach relevant logs

## Code of Conduct

- Be respectful and inclusive
- Welcome newcomers
- Focus on constructive feedback
- Help maintain a positive community

## License

By contributing, you agree that your contributions will be licensed under GPL-2.0.