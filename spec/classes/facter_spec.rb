# frozen_string_literal: true

require 'spec_helper'

describe 'facter' do
  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      let(:base) do
        if os_facts[:os]['family'] == 'windows'
          'C:/ProgramData/PuppetLabs/facter'
        else
          '/etc/puppetlabs/facter'
        end
      end
      let(:facts_dir) { "#{base}/facts.d" }

      context 'with defaults' do
        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_file(base).with_ensure('directory') }
        it { is_expected.to contain_file(facts_dir).with_ensure('directory') }
        it { is_expected.to have_facter__fact_resource_count(0) }
      end

      context 'with fact_hash' do
        let(:params) do
          {
            fact_hash: {
              'datacenter' => 'us_west',
              'removed' => 'absent',
              'cluster' => { 'value' => 'web', 'file_name' => 'cluster_info' },
              'gone' => { 'ensure' => 'absent' },
              'structured' => { 'value' => { 'tier' => 'web' } },
              'count' => 3,
            },
          }
        end

        it { is_expected.to compile.with_all_deps }
        it { is_expected.to contain_facter__fact('datacenter').with(ensure: 'present', value: 'us_west') }
        it { is_expected.to contain_facter__fact('removed').with_ensure('absent') }
        it { is_expected.to contain_facter__fact('cluster').with(ensure: 'present', value: 'web', file_name: 'cluster_info') }
        it { is_expected.to contain_facter__fact('gone').with_ensure('absent') }
        it { is_expected.to contain_facter__fact('structured').with_value({ 'tier' => 'web' }) }
        it { is_expected.to contain_facter__fact('count').with_value(3) }
        it { is_expected.to contain_file("#{facts_dir}/cluster_info.yaml").with_content("---\ncluster: web\n") }
        it { is_expected.to contain_file("#{facts_dir}/removed.yaml").with_ensure('absent') }
      end

      context 'with disable_reserved_absent' do
        let(:params) do
          {
            disable_reserved_absent: true,
            fact_hash: {
              'literal' => 'absent',
              'gone' => { 'ensure' => 'absent' },
            },
          }
        end

        it { is_expected.to contain_facter__fact('literal').with(ensure: 'present', value: 'absent') }
        it { is_expected.to contain_file("#{facts_dir}/literal.yaml").with_content("---\nliteral: absent\n") }
        it { is_expected.to contain_facter__fact('gone').with_ensure('absent') }
      end

      context 'with an unknown key in a fact_hash entry' do
        let(:params) { { fact_hash: { 'bad' => { 'valu' => 'typo' } } } }

        it { is_expected.to compile.and_raise_error(%r{valu}) }
      end
    end
  end

  # FacterDB no longer ships RHEL 7 fact sets, so on_supported_os skips it.
  # Build them from the OracleLinux 7 set to keep RHEL 7 covered.
  context 'on redhat-7-x86_64 (derived from OracleLinux 7 facts)' do
    let(:facts) do
      ol7 = on_supported_os.find { |os, _| os.start_with?('oraclelinux-7') }.last
      ol7.merge(os: ol7[:os].merge('name' => 'RedHat'))
    end
    let(:params) { { fact_hash: { 'datacenter' => 'us_west' } } }

    it { is_expected.to compile.with_all_deps }
    it { is_expected.to contain_file('/etc/puppetlabs/facter/facts.d/datacenter.yaml').with_content("---\ndatacenter: us_west\n") }
  end

  context 'with a custom facts_dir that has a trailing slash' do
    let(:facts) { on_supported_os.find { |_, f| f[:kernel] == 'Linux' }.last }
    let(:params) { { facts_dir: '/opt/facts/facts.d/', fact_hash: { 'role' => 'db' } } }

    it { is_expected.to contain_file('/opt/facts').with_ensure('directory') }
    it { is_expected.to contain_file('/opt/facts/facts.d').with_ensure('directory') }
    it { is_expected.to contain_file('/opt/facts/facts.d/role.yaml').that_requires('File[/opt/facts/facts.d]') }
  end

  context 'with a relative facts_dir' do
    let(:facts) { on_supported_os.find { |_, f| f[:kernel] == 'Linux' }.last }
    let(:params) { { facts_dir: 'facts.d' } }

    it { is_expected.to compile.and_raise_error(%r{facts_dir}) }
  end
end
