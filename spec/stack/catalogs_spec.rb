# frozen_string_literal: true

# Compiles full-stack catalogs: a Puppet environment built from
# simp-environment-skeleton (hiera.yaml, scenario data, site.pp) and the
# modules installed from a Puppetfile, for each SIMP scenario and each
# supported EL major release. This catches breakage that no single module's
# tests can see, such as a compliance profile that references a module SIMP
# no longer ships, or a module asserting an optional dependency version.
#
# A compile error, or any error-level message logged while compiling, fails
# the example.
#
# Run with `bundle exec rake stack:catalogs[pinned]` (or `[branches]`).

# Each catalog is compiled once in a before(:all) block and shared by the
# examples that check it; compiling per example would multiply the run time.
# rubocop:disable RSpec/BeforeAfterAll, RSpec/InstanceVariable

require_relative 'catalog_helper'

describe "Stack catalogs with Puppetfile.#{StackHelper.puppetfile}" do
  before(:all) do
    unless File.directory?(StackCatalogs.skeleton_env)
      raise "No simp-environment-skeleton at #{StackHelper.skeleton_dir}; run `rake stack:skeleton` first"
    end

    if StackHelper.installed_modules.empty?
      raise "Nothing installed in #{StackHelper.moduledir}; run `rake stack:install` first"
    end

    StackCatalogs.init_puppet
  end

  it 'has a compliance_engine::enforcement level in the skeleton hiera.yaml' do
    expect(StackCatalogs.compliance_engine_level?).to be(true),
      "simp-environment-skeleton #{StackHelper.skeleton_ref} has no compliance_engine::enforcement level " \
      'in hiera.yaml, so SIMP modules would compile without simp:defaults (simp/simp-environment-skeleton#75)'
  end

  it 'installs every module that the skeleton hiera.yaml uses as a backend' do
    expect(StackCatalogs.missing_backend_modules).to be_empty,
      "hiera.yaml uses functions from modules that aren't in Puppetfile.#{StackHelper.puppetfile}: " \
      "#{StackCatalogs.missing_backend_modules.join(', ')}"
  end

  StackCatalogs::SCENARIOS.each do |scenario|
    context "with the #{scenario} scenario" do
      before(:all) do
        unless StackCatalogs.compliance_engine_level?
          skip('The skeleton hiera.yaml has no compliance_engine::enforcement level (see the failing example above)')
        end
        unless StackCatalogs.missing_backend_modules.empty?
          skip("hiera.yaml needs modules that aren't installed: #{StackCatalogs.missing_backend_modules.join(', ')}")
        end

        StackCatalogs.build_environment(scenario)
      end

      StackCatalogs.os_facts.each do |os, facts|
        context "on #{os}" do
          before(:all) do
            @catalog, @error, @errors = StackCatalogs.compile(scenario, facts)
          end

          it 'compiles' do
            expect(@error).to be_nil
          end

          it 'logs no errors while compiling' do
            expect(@errors).to be_empty, "Errors logged:\n  #{@errors.join("\n  ")}"
          end

          next unless scenario == 'simp'

          it 'manages sshd through simp:defaults' do
            skip('the catalog did not compile') unless @catalog
            expect(@catalog.resource('Service[sshd]')).not_to be_nil
          end

          it 'does not include the archived tcpwrappers module' do
            skip('the catalog did not compile') unless @catalog
            expect(@catalog.classes).not_to include('tcpwrappers')
          end
        end
      end
    end
  end
end
# rubocop:enable RSpec/BeforeAfterAll, RSpec/InstanceVariable
