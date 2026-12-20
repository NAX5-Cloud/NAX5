# NAX5 build automation

Windows x64 is the supported release platform. The default branch is
`task4-auto-remote-play`. Use the version in the root VERSION file. The
released source is the commit referenced by the release tag and BUILD-INFO.

- NAX5 product checks run on pushes and pull requests targeting the default branch.
- NAX5 Windows x64 builds the product, runs the client tests and verifies the
  installer on a Windows runner. The same workflow can be started manually.
  CI artifacts are for testing. Uploading them to GitHub Releases is a separate step.
- macOS, AppImage and Flatpak workflows remain available through Run workflow.
  These are upstream packaging experiments. They do not publish NAX5 releases.
  Verify branding, dependencies and GPU playback on each target before distribution.
- The inherited cross-platform PR, weekly, release, Discord and alternative
  Windows/Switch jobs are preserved in this directory outside GitHub Actions.
  Review triggers, write permissions, credentials and dependency versions before reuse.

To reproduce the published Build 17 use its tag with the original MINGW64
toolchain. For a fresh CI installation use UCRT64. Never mix their DLLs or
reuse a CMake build directory across the two toolchains.
