# frozen_string_literal: true

require 'spec_helper'
require 'fileutils'
require 'tmpdir'

describe 'facter::remove_fact task' do
  let(:dir) { Dir.mktmpdir }
  let(:fact_file) { File.join(dir, 'datacenter.yaml') }

  after { FileUtils.remove_entry(dir) }

  before do
    File.write(fact_file, "---\ndatacenter: us_west\n")
  end

  it 'removes the fact file' do
    result, status = run_task('remove_fact', name: 'datacenter', facts_dir: dir)

    expect(status).to be_success
    expect(result).to include('status' => 'success', 'path' => fact_file)
    expect(File).not_to exist(fact_file)
  end

  it 'fails when the fact file does not exist' do
    result, status = run_task('remove_fact', name: 'missing', facts_dir: dir)

    expect(status).not_to be_success
    expect(result['_error']['kind']).to eq('lcrownover-facter/not-found')
  end

  it 'changes nothing in noop mode' do
    result, status = run_task('remove_fact', name: 'datacenter', facts_dir: dir, _noop: true)

    expect(status).to be_success
    expect(result['status']).to eq('noop')
    expect(File).to exist(fact_file)
  end

  it 'rejects an invalid name' do
    result, status = run_task('remove_fact', name: '../datacenter', facts_dir: dir)

    expect(status).not_to be_success
    expect(result['_error']['kind']).to eq('lcrownover-facter/invalid-name')
    expect(File).to exist(fact_file)
  end
end
