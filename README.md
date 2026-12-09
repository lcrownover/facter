# facter

Manage [external facts](https://github.com/OpenVoxProject/openvox-docs/blob/master/docs/_openfact_latest/external_facts.md)
from Puppet code, Hiera, or Bolt tasks.

Each fact is written as a YAML file in Facter's `facts.d` directory. The file
is named after the fact and contains the fact's value:

```yaml
datacenter: us_west
```

## Table of contents

1. [Setup](#setup)
1. [Usage](#usage)
1. [Tasks](#tasks)
1. [Reference](#reference)
1. [Limitations](#limitations)
1. [Upgrading from 1.x](#upgrading-from-1x)
1. [Development](#development)

## Setup

Requirements:

* OpenVox or Puppet 8 or 9
* [puppetlabs/stdlib](https://forge.puppet.com/modules/puppetlabs/stdlib) 9.x or 10.x

Include the class:

```puppet
include facter
```

This creates the external facts directory if it doesn't exist:

| OS      | Directory                                  |
|---------|--------------------------------------------|
| Linux   | `/etc/puppetlabs/facter/facts.d`           |
| Windows | `C:/ProgramData/PuppetLabs/facter/facts.d` |

Set `facter::facts_dir` to use a different directory.

## Usage

### In Puppet code

Set a fact:

```puppet
facter::fact { 'datacenter':
  value => 'us_west',
}
```

Values can be strings, numbers, booleans, arrays or hashes:

```puppet
facter::fact { 'app':
  value => { 'tier' => 'web', 'ports' => [80, 443] },
}
```

Strings, integers and booleans are written unquoted, as in 1.x, and Facter
reads the file as YAML. A string that looks like another type is read as that
type: `'123'` becomes the integer `123`, `'no'` and `'off'` become `false`,
`'yes'` and `'on'` become `true`, and `''` or `'null'` leave the fact unset.
Strings containing `: `, ` #` or a newline produce a file Facter can't read.
Floats, arrays and hashes are written as properly quoted YAML.

Write the fact to a file with a different name (`my_datacenter.yaml`):

```puppet
facter::fact { 'datacenter':
  file_name => 'my_datacenter',
  value     => 'us_west',
}
```

Remove a fact you previously set:

```puppet
facter::fact { 'datacenter':
  ensure => absent,
}
```

### In Hiera

Set facts with `facter::fact_hash`:

```yaml
facter::fact_hash:
  datacenter: 'us_west'
  cluster: 'web'
```

To pass other parameters, give the fact a hash of `facter::fact` parameters.
Because of this, a structured (hash) fact must be set with the `value` key:

```yaml
facter::fact_hash:
  cluster:
    value: 'web'
    file_name: 'cluster_info'
  app:
    value:
      tier: 'web'
      ports: [80, 443]
```

Remove a fact:

```yaml
facter::fact_hash:
  cluster:
    ensure: 'absent'
```

Or use the shorter form, with the reserved value `absent`:

```yaml
facter::fact_hash:
  cluster: 'absent'
```

If you need to set a fact to the string `absent`, set
`facter::disable_reserved_absent: true`. Facts can then only be removed with
`ensure: 'absent'`.

## Tasks

The module includes two tasks for [OpenBolt](https://github.com/OpenVoxProject/openbolt)
or Bolt. They need the OpenVox or Puppet agent on the target, and write the same
files as `facter::fact`. Both support `--noop`.

### set_fact

Writes `NAME.yaml` with the given value, creating the facts directory if needed:

```bash
bolt task run facter::set_fact --targets web1.example.com name=datacenter value=us_west
```

Pass structured values as JSON:

```bash
bolt task run facter::set_fact --targets web1.example.com \
  --params '{"name": "app", "value": {"tier": "web", "ports": [80, 443]}}'
```

### remove_fact

Deletes `NAME.yaml`. Fails if the file doesn't exist:

```bash
bolt task run facter::remove_fact --targets web1.example.com name=datacenter
```

Both tasks accept an optional `facts_dir` parameter if you don't use the default directory.

## Reference

See [REFERENCE.md](REFERENCE.md) for every parameter. It is generated from the
code comments with [openvox-strings](https://github.com/voxpupuli/openvox-strings):

```bash
bundle exec rake strings:generate:reference
```

## Limitations

* Fact names and `file_name` must start with a lowercase letter and contain
  only lowercase letters, digits and underscores.
* RHEL 7 and Oracle Linux 7 are supported only on OpenVox or Puppet 8. Neither
  9.x release ships agent packages for Enterprise Linux 7.

## Upgrading from 1.x

Version 2.0.0 has breaking changes:

* OpenVox or Puppet 8 or later is required, along with stdlib 9 or later.
* Fact names are now validated properly. Names with uppercase letters, hyphens
  or other characters, which 1.x accepted by mistake, now fail to compile.
* Strings, integers and booleans are still written exactly as 1.x wrote them,
  so existing fact files don't change and Facter reads the same types.
* `facter::facts_dir` no longer needs a trailing slash. Values with one still work.
* `facter::params` is removed. Set `facter::facts_dir` instead of relying on it.
* An unknown key in a `fact_hash` entry (for example a typo of `value`) now
  fails instead of being ignored.

## Development

Tests use the [Vox Pupuli DevKit](https://github.com/OpenVoxProject/openvox-docs/tree/master/docs/_ecosystem_latest/devkit).
With Ruby 3.2 or later:

```bash
bundle config set --local path vendor/bundle
bundle install
bundle exec rake test        # syntax, lint, rubocop and unit tests
```

Set `OPENVOX_GEM_VERSION` to test a specific release, for example
`OPENVOX_GEM_VERSION='~> 9.0' bundle install`.

Without a local Ruby, run the same checks in the [VoxBox](https://github.com/voxpupuli/container-voxbox) container:

```bash
docker run --rm -v "$PWD:/repo" ghcr.io/voxpupuli/voxbox:10.1.4-openvox8 test
```

CI runs on GitHub Actions with the [gha-puppet](https://github.com/voxpupuli/gha-puppet)
workflows, against each OpenVox major release in `metadata.json`.
