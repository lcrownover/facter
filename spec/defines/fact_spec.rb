# frozen_string_literal: true

require 'spec_helper'

describe 'facter::fact' do
  let(:pre_condition) { 'include facter' }
  let(:title) { 'facter_spec_test' }

  on_supported_os.each do |os, os_facts|
    context "on #{os}" do
      let(:facts) { os_facts }

      let(:facts_dir) do
        if os_facts[:os]['family'] == 'windows'
          'C:/ProgramData/PuppetLabs/facter/facts.d'
        else
          '/etc/puppetlabs/facter/facts.d'
        end
      end

      {
        'simple string' => ['abc', "---\nfacter_spec_test: abc\n"],
        'string needing quotes' => ['foo: bar', "---\nfacter_spec_test: 'foo: bar'\n"],
        'string that YAML reads as a boolean' => ['yes', "---\nfacter_spec_test: 'yes'\n"],
        'multiline string' => ["abc\n123 - you & me", "---\nfacter_spec_test: |-\n  abc\n  123 - you & me\n"],
        'empty string' => ['', "---\nfacter_spec_test: ''\n"],
        'boolean' => [true, "---\nfacter_spec_test: true\n"],
        'integer' => [321, "---\nfacter_spec_test: 321\n"],
        'float' => [3.1415, "---\nfacter_spec_test: 3.1415\n"],
        'array' => [%w[a b], "---\nfacter_spec_test:\n- a\n- b\n"],
        'hash' => [{ 'a' => 'b' }, "---\nfacter_spec_test:\n  a: b\n"],
      }.each do |desc, (value, content)|
        context "with a #{desc} value" do
          let(:params) { { value: value } }

          it { is_expected.to compile.with_all_deps }

          it do
            is_expected.to contain_file("#{facts_dir}/facter_spec_test.yaml")
              .with_ensure('file')
              .with_content(content)
              .that_requires("File[#{facts_dir}]")
          end
        end
      end

      context 'without a value' do
        it { is_expected.to contain_file("#{facts_dir}/facter_spec_test.yaml").with_content("---\nfacter_spec_test:\n") }
      end

      context 'with file_name' do
        let(:params) { { value: 'us_west', file_name: 'my_datacenter' } }

        it { is_expected.to contain_file("#{facts_dir}/my_datacenter.yaml").with_content("---\nfacter_spec_test: us_west\n") }
        it { is_expected.not_to contain_file("#{facts_dir}/facter_spec_test.yaml") }
      end

      context 'with ensure => absent' do
        let(:params) { { ensure: 'absent' } }

        it { is_expected.to contain_file("#{facts_dir}/facter_spec_test.yaml").with_ensure('absent') }
      end
    end
  end

  context 'on a Linux node' do
    let(:facts) { on_supported_os.find { |_, f| f[:kernel] == 'Linux' }.last }

    %w[Datacenter my-fact 1abc _abc my.fact].each do |bad_title|
      context "with invalid fact name '#{bad_title}'" do
        let(:title) { bad_title }
        let(:params) { { value: 'x' } }

        it { is_expected.to compile.and_raise_error(%r{invalid fact name}) }
      end
    end

    %w[My_File my-file ../etc/passwd].each do |bad_file|
      context "with invalid file_name '#{bad_file}'" do
        let(:params) { { value: 'x', file_name: bad_file } }

        it { is_expected.to compile.and_raise_error(%r{file_name}) }
      end
    end

    context 'without the facter class' do
      let(:pre_condition) { '' }
      let(:params) { { value: 'x' } }

      it { is_expected.to compile.and_raise_error(%r{Class "facter" must be included}) }
    end
  end
end
