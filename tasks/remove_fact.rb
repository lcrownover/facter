#!/opt/puppetlabs/puppet/bin/ruby
# frozen_string_literal: true

# Removes <name>.yaml from Facter's external facts directory.

require 'json'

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

def remove_fact(params)
  name = params['name'].to_s
  raise TaskError.new("invalid fact name '#{name}': it must start with a lowercase letter and contain only lowercase letters, digits and underscores", 'invalid-name') unless NAME_PATTERN.match?(name)

  facts_dir = params['facts_dir'] || default_facts_dir
  path = File.join(facts_dir, "#{name}.yaml")

  raise TaskError.new("fact file does not exist: #{path}", 'not-found') unless File.exist?(path)
  return { status: 'noop', message: "Would remove #{path}", path: path } if params['_noop']

  begin
    File.delete(path)
  rescue SystemCallError => e
    raise TaskError.new("failed to remove #{path}: #{e.message}", 'remove-failed')
  end

  { status: 'success', message: "Removed #{path}", path: path }
end

begin
  params = JSON.parse($stdin.read)
  puts remove_fact(params).to_json
rescue TaskError => e
  puts({ _error: { msg: e.message, kind: e.kind, details: {} } }.to_json)
  exit 1
rescue JSON::ParserError => e
  puts({ _error: { msg: "invalid task input: #{e.message}", kind: "#{ERROR_KIND}/invalid-input", details: {} } }.to_json)
  exit 1
end
