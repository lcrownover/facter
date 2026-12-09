#!/opt/puppetlabs/puppet/bin/ruby
# frozen_string_literal: true

# Writes <name>.yaml to Facter's external facts directory, the same way the
# facter::fact defined type does.

require 'fileutils'
require 'json'
require 'yaml'

NAME_PATTERN = %r{\A[a-z][a-z0-9_]*\z}.freeze
ERROR_KIND = 'lcrownover-facter'

# A task failure that is reported to Bolt as an _error object.
class TaskError < StandardError
  attr_reader :kind

  def initialize(msg, kind)
    super(msg)
    @kind = "#{ERROR_KIND}/#{kind}"
  end
end

def default_facts_dir
  if Gem.win_platform?
    'C:/ProgramData/PuppetLabs/facter/facts.d'
  else
    '/etc/puppetlabs/facter/facts.d'
  end
end

def write_fact(params)
  name = params['name'].to_s
  raise TaskError.new("invalid fact name '#{name}': it must start with a lowercase letter and contain only lowercase letters, digits and underscores", 'invalid-name') unless NAME_PATTERN.match?(name)
  raise TaskError.new('the value parameter is required', 'missing-value') unless params.key?('value')

  value = params['value']
  facts_dir = params['facts_dir'] || default_facts_dir
  path = File.join(facts_dir, "#{name}.yaml")
  content = YAML.dump({ name => value })

  return { status: 'noop', message: "Would set #{name} in #{path}", path: path } if params['_noop']

  begin
    FileUtils.mkdir_p(facts_dir)
    File.write(path, content)
    written = YAML.safe_load_file(path)
  rescue SystemCallError, Psych::Exception => e
    raise TaskError.new("failed to write #{path}: #{e.message}", 'write-failed')
  end
  raise TaskError.new("#{path} does not contain the expected fact", 'verify-failed') unless written == { name => value }

  { status: 'success', message: "Set #{name} in #{path}", path: path }
end

begin
  params = JSON.parse($stdin.read)
  puts write_fact(params).to_json
rescue TaskError => e
  puts({ _error: { msg: e.message, kind: e.kind, details: {} } }.to_json)
  exit 1
rescue JSON::ParserError => e
  puts({ _error: { msg: "invalid task input: #{e.message}", kind: "#{ERROR_KIND}/invalid-input", details: {} } }.to_json)
  exit 1
end
