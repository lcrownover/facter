# frozen_string_literal: true

require 'spec_helper'
require 'date'
require 'yaml'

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

      # Values of the types 1.x accepted must be written byte for byte as 1.x
      # wrote them ("<name>: <value>\n", unquoted), so existing facts keep
      # the types Facter reads for them. Do not change these to quoted YAML.
      {
        'simple string' => ['abc', "facter_spec_test: abc\n"],
        'numeric string' => ['123', "facter_spec_test: 123\n"],
        'string that YAML reads as a boolean' => ['no', "facter_spec_test: no\n"],
        'string with a colon' => ['foo: bar', "facter_spec_test: foo: bar\n"],
        'multiline string' => ["abc\n123 - you & me", "facter_spec_test: abc\n123 - you & me\n"],
        'empty string' => ['', "facter_spec_test: \n"],
        'boolean' => [true, "facter_spec_test: true\n"],
        'false' => [false, "facter_spec_test: false\n"],
        'integer' => [321, "facter_spec_test: 321\n"],
        # Types 1.x rejected are written as YAML.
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
        it { is_expected.to contain_file("#{facts_dir}/facter_spec_test.yaml").with_content("facter_spec_test: \n") }
      end

      context 'with file_name' do
        let(:params) { { value: 'us_west', file_name: 'my_datacenter' } }

        it { is_expected.to contain_file("#{facts_dir}/my_datacenter.yaml").with_content("facter_spec_test: us_west\n") }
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

    # The types Facter reads from the file, parsed the way OpenFact's YAML
    # external fact parser does. These match 1.x; a change here changes the
    # type of a fact on every node that sets it.
    {
      'us_west' => 'us_west',
      '123' => 123,
      '1.5' => 1.5,
      'true' => true,
      'yes' => true,
      'no' => false,
      'off' => false,
      'null' => nil,
      '' => nil,
      false => false,
      42 => 42,
      { 'tier' => 'web' } => { 'tier' => 'web' },
    }.each do |value, read_as|
      context "with value #{value.inspect}" do
        let(:params) { { value: value } }

        it "is read by Facter as #{read_as.inspect}" do
          content = catalogue.resource('File', '/etc/puppetlabs/facter/facts.d/facter_spec_test.yaml')[:content]
          expect(YAML.safe_load(content, permitted_classes: [Date], aliases: true)).to eq('facter_spec_test' => read_as)
        end
      end
    end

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
