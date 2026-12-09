# frozen_string_literal: true

require 'spec_helper'
require 'fileutils'
require 'tmpdir'
require 'yaml'

describe 'facter::set_fact task' do
  let(:dir) { Dir.mktmpdir }
  let(:facts_dir) { File.join(dir, 'facts.d') }
  let(:fact_file) { File.join(facts_dir, 'datacenter.yaml') }

  after { FileUtils.remove_entry(dir) }

  it 'creates the facts directory and writes the fact as YAML' do
    result, status = run_task('set_fact', name: 'datacenter', value: 'us_west', facts_dir: facts_dir)

    expect(status).to be_success
    expect(result).to include('status' => 'success', 'path' => fact_file)
    expect(File.read(fact_file)).to eq("---\ndatacenter: us_west\n")
  end

  it 'quotes values that YAML would otherwise misread' do
    run_task('set_fact', name: 'datacenter', value: "it's: yes", facts_dir: facts_dir)

    expect(YAML.safe_load_file(fact_file)).to eq('datacenter' => "it's: yes")
  end

  it 'writes structured values' do
    value = { 'tier' => 'web', 'ports' => [80, 443] }
    run_task('set_fact', name: 'datacenter', value: value, facts_dir: facts_dir)

    expect(YAML.safe_load_file(fact_file)).to eq('datacenter' => value)
  end

  it 'replaces an existing fact' do
    run_task('set_fact', name: 'datacenter', value: 'old', facts_dir: facts_dir)
    run_task('set_fact', name: 'datacenter', value: 'new', facts_dir: facts_dir)

    expect(YAML.safe_load_file(fact_file)).to eq('datacenter' => 'new')
  end

  it 'changes nothing in noop mode' do
    result, status = run_task('set_fact', name: 'datacenter', value: 'x', facts_dir: facts_dir, _noop: true)

    expect(status).to be_success
    expect(result['status']).to eq('noop')
    expect(File).not_to exist(facts_dir)
  end

  ['Datacenter', 'my-fact', '1abc', '../escape'].each do |bad|
    it "rejects the invalid name '#{bad}'" do
      result, status = run_task('set_fact', name: bad, value: 'x', facts_dir: facts_dir)

      expect(status).not_to be_success
      expect(result['_error']['kind']).to eq('lcrownover-facter/invalid-name')
      expect(Dir.glob(File.join(dir, '**', '*.yaml'))).to be_empty
    end
  end

  it 'requires a value' do
    result, status = run_task('set_fact', name: 'datacenter', facts_dir: facts_dir)

    expect(status).not_to be_success
    expect(result['_error']['kind']).to eq('lcrownover-facter/missing-value')
  end
end
