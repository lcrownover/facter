# @summary Manages external facts in Facter's `facts.d` directory
#
# Creates the external facts directory so that facts can be managed with the
# `facter::fact` defined type, or from Hiera with the `fact_hash` parameter.
#
# @example Basic usage
#   include facter
#
# @example Manage facts with fact_hash
#   class { 'facter':
#     fact_hash => {
#       'datacenter' => 'us_west',
#       'cluster'    => { 'value' => 'web', 'file_name' => 'cluster_info' },
#       'old_fact'   => 'absent',
#     },
#   }
#
# @param facts_dir
#   Absolute path of the external facts directory. The directory and its
#   parent are created if they don't exist. On Windows the default is
#   `C:/ProgramData/PuppetLabs/facter/facts.d`, set in the module's Hiera data.
# @param fact_hash
#   Facts to manage, keyed by fact name. Each value is one of:
#   * the fact's value (a string, number, boolean, array or hash),
#   * the string `'absent'`, to remove the fact (see `disable_reserved_absent`), or
#   * a hash of `facter::fact` parameters (`ensure`, `value`, `file_name`).
#   Because a hash value is read as parameters, set a structured (hash) fact
#   with the `value` key.
# @param disable_reserved_absent
#   When `true`, the string `'absent'` in `fact_hash` is written as the fact's
#   value instead of removing the fact. Facts can still be removed with
#   `ensure: 'absent'`.
class facter (
  Stdlib::Absolutepath  $facts_dir               = '/etc/puppetlabs/facter/facts.d',
  Hash[String[1], Data] $fact_hash               = {},
  Boolean               $disable_reserved_absent = false,
) {
  # Normalize so file paths built from this have exactly one separator.
  $dir = $facts_dir.regsubst(/[\\\/]+\z/, '')
  $parent_dir = $dir.regsubst(/[\\\/][^\\\/]+\z/, '')

  file { [$parent_dir, $dir]:
    ensure => directory,
  }

  $fact_hash.each |String[1] $fact_name, Data $fact_value| {
    if $fact_value =~ Hash {
      facter::fact { $fact_name:
        * => $fact_value,
      }
    } else {
      $ensure = ($fact_value == 'absent' and !$disable_reserved_absent) ? {
        true    => 'absent',
        default => 'present',
      }

      facter::fact { $fact_name:
        ensure => $ensure,
        value  => $fact_value,
      }
    }
  }
}
