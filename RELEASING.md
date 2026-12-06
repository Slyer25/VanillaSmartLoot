# Release policy

## When to publish a new addon project

Use local development and installable test ZIPs for early prototypes. Keep version history and test notes from the start, but do not publish public releases until the addon has a coherent core feature set, has been tested in the intended client, and third-party data/licenses have been checked. A private repository is optional during early development. Decide explicitly when to introduce public GitHub releases; there is no fixed version-number threshold. Historical prototype releases need not be published. Existing public projects and historical releases are not changed by this policy.

## Normal releases

1. Develop and test a coherent version. Update the TOC, Lua version/migration handling, in-addon documentation and CHANGELOG.md together in one commit (or merge a tested branch).
2. Commit or merge to main on GitHub. Do not create the release tag on a local checkout.
3. The Validate and publish workflow checks the version, runs syntax checks and regression tests, then packages the exact tested commit.
4. A new version is tagged and published as a pre-release, with version-specific release notes. The workflow verifies the ZIP version and file contents. GitHub Releases is the installable distribution source.
5. Validate in the actual game client. Promote to stable/latest via the release edit page only after the live checklist passes.
6. Documentation or infrastructure changes with an unchanged addon tree do not republish a version. Changes inside the addon directory require a version bump; never replace existing release assets or move published tags during ordinary development.

## Recovery

Use Package historical releases from main with an existing tag (or all) only if a historical release is missing. It validates tag/TOC/ZIP versions and never replaces an existing release. Missing or incorrect tags require deliberate investigation and repair, not automatic force-updates. Prefer a new patch release for a defect in a published version.

## Shared conventions for future addons

- Keep the repository as the source of truth once the project is ready for GitHub.
- Use semantic versioning, a changelog, license and install-ready ZIP with one addon directory at the root.
- Test before publishing, and tag the exact tested commit automatically using GitHub Actions.
- Do not require the player's local Git checkout, terminal or token for ordinary releases.
- Preserve immutable releases and separate automated validation from in-game acceptance.
- Use pre-releases by default for new, unvalidated versions.
