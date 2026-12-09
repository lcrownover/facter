# Changelog

All notable changes to this project are documented in this file.
The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/).

## [2.0.0]

### Breaking changes

- Require OpenVox or Puppet 8 or later (`>= 8.0.0 < 10.0.0`) and puppetlabs/stdlib 9 or later.
- Fact names and `file_name` are validated properly. 1.x matched the regex
  anywhere in the name, so names with uppercase letters, hyphens or other
  characters were accepted; they now fail to compile.
- Fact files are written as real YAML. Existing fact files are rewritten once,
  with the same data, on the first run after upgrading.
- `facter::params` is removed. The Windows default for `facts_dir` now comes from
  the module's Hiera data.
- An unknown key in a `fact_hash` entry now fails instead of being ignored.
- The `remove_fact` and `set_fact` tasks report failures as `_error` objects with
  `lcrownover-facter/*` kinds, and their `name` parameter is validated properly.

### Added

- Structured facts: values can be arrays, hashes and floats as well as strings,
  numbers and booleans. (The specs for this were added in 2022, but the code
  change never landed.)
- `file_name` can be set from Hiera in `fact_hash`.
- The tasks support `--noop`, accept structured values, and take an optional
  `facts_dir` parameter.
- OpenVox 8 and 9, Puppet 9, and current platforms: RHEL, Rocky and AlmaLinux
  8 to 10, Debian 11 to 13, Ubuntu 22.04 and 24.04, Windows Server 2016 to 2025.
  RHEL 7 and Oracle Linux 7 remain supported on version 8.
- `REFERENCE.md`, generated with openvox-strings.

### Fixed

- Values that aren't plain words (for example `foo: bar`, `yes`, or text with
  `#` or newlines) are quoted, so Facter reads them correctly.
- Fact files explicitly depend on the facts directory instead of relying on
  manifest order.
- The facts directory is created with `file` resources instead of a `mkdir -p`
  exec, which isn't portable to Windows.
- `set_fact` checks the file it wrote; the old `facter` call never received the
  fact name.
- `remove_fact` had `set_fact`'s description.

### Changed

- Replaced the PDK 1.14 scaffolding and Travis, AppVeyor and GitLab CI with the
  Vox Pupuli DevKit (`voxpupuli-test`) and GitHub Actions (`gha-puppet`).

## [1.0.0]

- Initial release: `facter` class, `facter::fact` defined type, and the
  `set_fact` and `remove_fact` tasks.
