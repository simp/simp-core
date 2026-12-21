# frozen_string_literal: true

# Builds Puppet environments from simp-environment-skeleton and the modules
# installed by `rake stack:install`, and compiles catalogs in them. Shared by
# the stack catalog checks (catalogs_spec.rb and iso_packages_spec.rb).

require_relative 'stack_helper'
require 'fileutils'
require 'puppet'
require 'rspec'
require 'simp/rspec-puppet-facts'
require 'facter'

module StackCatalogs
  extend Simp::RspecPuppetFacts

  SCENARIOS = ['simp', 'simp_lite', 'poss'].freeze
  OS_RELEASES = ['8', '9', '10'].freeze
  CERTNAME = 'node.example.com'

  # Stand-in for what `simp config` writes for a new site
  SIMP_CONFIG_SETTINGS = {
    'simp_options::trusted_nets' => ['10.0.0.0/8'],
    'simp_options::puppet::server' => 'puppet.example.com',
    'simp_options::puppet::ca' => 'puppet.example.com',
    'simp_grub::admin' => 'root',
    'simp_grub::password' => 'grub.pbkdf2.sha512.10000.ABCD',
  }.freeze

  module_function

  def skeleton_env
    File.join(StackHelper.skeleton_dir, 'environments', 'puppet')
  end

  def environmentpath
    File.join(StackHelper.work_dir, 'environments')
  end

  def hiera_levels
    YAML.safe_load_file(File.join(skeleton_env, 'hiera.yaml'))['hierarchy'] || []
  end

  def compliance_engine_level?
    hiera_levels.any? { |level| level['lookup_key'] == 'compliance_engine::enforcement' }
  end

  # Modules whose namespaced Hiera backend functions (e.g.
  # compliance_engine::enforcement) hiera.yaml uses but which aren't installed
  def missing_backend_modules
    keys = ['lookup_key', 'data_hash', 'data_dig']
    hiera_levels.flat_map { |level| level.values_at(*keys).compact }
                .select { |f| f.include?('::') }
                .map { |f| f.split('::').first }
                .uniq
                .reject { |m| StackHelper.installed_modules.key?(m) }
  end

  # Build environments/<scenario> from the skeleton and the installed modules.
  # `settings` are added to SIMP_CONFIG_SETTINGS.
  def build_environment(scenario, settings = {})
    env = File.join(environmentpath, scenario)
    FileUtils.rm_rf(env)
    FileUtils.mkdir_p(env)
    ['hiera.yaml', 'data', 'manifests'].each { |p| FileUtils.cp_r(File.join(skeleton_env, p), env) }
    FileUtils.ln_s(StackHelper.moduledir, File.join(env, 'modules'))

    site_pp = File.join(env, 'manifests', 'site.pp')
    content = File.read(site_pp)
    raise "#{site_pp} doesn't set $simp_scenario" unless content.match?(%r{^\$simp_scenario\s*=})

    File.write(site_pp, content.sub(%r{^\$simp_scenario\s*=.*$}, "$simp_scenario = '#{scenario}'"))
    File.write(File.join(env, 'data', 'simp_config_settings.yaml'), SIMP_CONFIG_SETTINGS.merge(settings).to_yaml)
    env
  end

  # Legacy fact names, from openfact's own fact definitions (some are
  # patterns, such as `ipaddress_.*`). OpenVox 8+ agents don't send them
  # (include_legacy_facts defaults to false), but simp-rspec-puppet-facts
  # merges them into every fact set. InternalFactLoader isn't a public API,
  # so fail loudly if it stops returning anything.
  def fact_loader
    @fact_loader ||= Facter::InternalFactLoader.new(['Linux', 'Rhel'])
  end

  def legacy_fact_patterns
    @legacy_fact_patterns ||= begin
      names = fact_loader.legacy_facts.map(&:name).uniq
      raise "openfact returned no legacy facts; can't filter them out of the fact sets" if names.empty?

      names.map { |n| Regexp.new("\\A#{n}\\z") }
    end
  end

  # A pattern such as `processor.*` also matches core facts (`processors`)
  def core_fact_names
    @core_fact_names ||= fact_loader.core_facts.map { |f| f.name.split('.').first }.uniq
  end

  def legacy_fact?(name)
    !core_fact_names.include?(name) && legacy_fact_patterns.any? { |re| re.match?(name) }
  end

  # Facts for each EL release, as an OpenVox 8+ agent sends them: without
  # legacy facts
  def os_facts(operatingsystem = 'RedHat', releases = OS_RELEASES)
    @os_facts ||= {}
    @os_facts[[operatingsystem, releases]] ||= on_supported_os(
      supported_os: [{ 'operatingsystem' => operatingsystem, 'operatingsystemrelease' => releases }],
    ).to_h do |os, facts|
      facts = JSON.parse(JSON.generate(facts)).reject { |name, _| legacy_fact?(name) }
      facts['networking'] = (facts['networking'] || {}).merge(
        'fqdn' => CERTNAME, 'hostname' => 'node', 'domain' => 'example.com',
      )
      facts['clientcert'] = CERTNAME
      [os, facts]
    end
  end

  def init_puppet
    return if @puppet_initialized

    Puppet.initialize_settings(
      [
        '--confdir', File.join(StackHelper.work_dir, 'puppet', 'conf'),
        '--vardir', File.join(StackHelper.work_dir, 'puppet', 'var'),
        '--codedir', File.join(StackHelper.work_dir, 'puppet', 'code'),
        '--environmentpath', environmentpath,
        '--vendormoduledir', StackHelper.vendordir,
        '--strict', 'warning'
      ],
    )
    @puppet_initialized = true
  end

  # Returns [catalog or nil, error message or nil, err-level log messages]
  def compile(environment, facts)
    collector = nil
    logs = []
    collector = Puppet::Test::LogCollector.new(logs)
    Puppet::Util::Log.newdestination(collector)
    node = Puppet::Node.new(CERTNAME, environment: environment)
    # As the server's node lookup does (Puppet::Node::Plain): store the facts
    # and make them top-scope variables, so `$::os` resolves as on a server.
    # Compiling freezes the values, so give each node its own copy.
    node.fact_merge(Puppet::Node::Facts.new(CERTNAME, Marshal.load(Marshal.dump(facts))))
    node.add_server_facts({})
    trusted = Puppet::Context::TrustedInformation.new('remote', CERTNAME, {})
    catalog = Puppet.override(trusted_information: trusted) { Puppet::Parser::Compiler.compile(node) }
    [catalog, nil, error_logs(logs)]
  rescue StandardError => e
    [nil, e.message, error_logs(logs)]
  ensure
    Puppet::Util::Log.close(collector)
  end

  def error_logs(logs)
    logs.select { |l| [:err, :alert, :emerg, :crit].include?(l.level) }.map(&:message).uniq
  end
end
