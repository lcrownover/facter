# @summary Manages one external fact file in Facter's `facts.d` directory
#
# Writes `<file_name>.yaml` to the directory managed by the `facter` class,
# containing the fact. The `facter` class must be included first.
#
# The resource title is the fact name. It must start with a lowercase letter
# and contain only lowercase letters, digits and underscores.
#
# @example Set a fact
#   facter::fact { 'datacenter':
#     value => 'us_west',
#   }
#
# @example Remove a fact
#   facter::fact { 'datacenter':
#     ensure => absent,
#   }
#
# @example Set a structured fact in a custom file
#   facter::fact { 'app':
#     file_name => 'app_facts',
#     value     => { 'tier' => 'web', 'ports' => [80, 443] },
#   }
#
# @param ensure
#   Whether the fact file should exist.
# @param value
#   The fact's value: a string, number, boolean, array or hash.
#
#   Strings, integers, booleans and `undef` are written exactly as in 1.x, as
#   `<name>: <value>` with no quoting. Facter parses the file as YAML, so a
#   string like `'123'`, `'no'` or `''` becomes an integer, a boolean or no
#   value. Write the type you want Facter to see, for example `false` rather
#   than `'no'`. Floats, arrays and hashes are written as YAML.
# @param file_name
#   Name of the fact file, without the `.yaml` extension. Same naming rules
#   as the fact name. Defaults to the fact name.
define facter::fact (
  Enum['present', 'absent']                $ensure    = 'present',
  Optional[Data]                           $value     = undef,
  Optional[Pattern[/\A[a-z][a-z0-9_]*\z/]] $file_name = undef,
) {
  if !defined(Class['facter']) {
    fail('Class "facter" must be included before using facter::fact')
  }

  if $title !~ /\A[a-z][a-z0-9_]*\z/ {
    fail("facter::fact: invalid fact name '${title}': it must start with a lowercase letter and contain only lowercase letters, digits and underscores")
  }

  $fact_file = $file_name.lest || { $title }
  $path = "${facter::dir}/${fact_file}.yaml"

  if $ensure == 'present' {
    # Values of the types 1.x accepted are written the way 1.x wrote them, so
    # existing facts keep the types Facter has always read for them.
    $content = $value ? {
      Variant[String, Boolean, Integer, Undef] => "${title}: ${value}\n",
      default                                  => stdlib::to_yaml({ $title => $value }),
    }

    file { $path:
      ensure  => file,
      content => $content,
      require => File[$facter::dir],
    }
  } else {
    file { $path:
      ensure => absent,
    }
  }
}
