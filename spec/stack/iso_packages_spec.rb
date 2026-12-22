# frozen_string_literal: true

# Checks that the SIMP ISO ships every package the shipped compliance
# profiles install. A SIMP server installed from the ISO has no other
# package source, so a missing package fails the Puppet run that enforces
# the profile.
#
# For each EL release that build/distributions/build_metadata.yaml builds:
# 1. Resolve the ISO package list (bolt_pulp3_config.yaml) in an
#    oraclelinux:<release> container, since the ISO is built from the
#    Oracle Linux DVD.
# 2. Compile the `simp` scenario on Oracle Linux facts with each compliance
#    profile enforced, and collect the packages the catalog installs.
# 3. Fail for any package that nothing on the ISO provides.
#
# Needs podman or docker (set STACK_CONTAINER_RUNTIME to choose) and network
# access to the Oracle Linux repositories.
#
# Run with `bundle exec rake stack:iso_packages[pinned]` (or `[branches]`).

# rubocop:disable RSpec/BeforeAfterAll, RSpec/InstanceVariable

require_relative 'catalog_helper'
require 'open3'

module StackIsoPackages
  DIST_DIR = File.join(StackHelper::BASE_DIR, 'build', 'distributions')
  RPM_PROVIDERS = ['yum', 'dnf', 'dnf5', 'rpm'].freeze

  module_function

  # The EL releases whose ISO is built
  def releases
    metadata = YAML.safe_load_file(File.join(DIST_DIR, 'build_metadata.yaml'))
    metadata.dig('distributions', 'RedHat').select { |_, v| v['build'] }.keys.map(&:to_s).sort_by(&:to_i)
  end

  def config_file(release)
    File.join(DIST_DIR, 'RedHat', release, 'x86_64', 'bolt_pulp3_config.yaml')
  end

  def allowlist
    @allowlist ||= YAML.safe_load_file(File.join(__dir__, 'iso_package_allowlist.yaml')) || []
  end

  def allowed?(package, release)
    allowlist.any? { |e| e['package'] == package && ['*', release].include?(e['release'].to_s) }
  end

  def container_runtime
    runtime = ENV.fetch('STACK_CONTAINER_RUNTIME', '')
    return runtime unless runtime.empty?

    runtime = ['podman', 'docker'].find { |r| system('which', r, out: File::NULL, err: File::NULL) }
    raise 'The ISO package check needs podman or docker (or set STACK_CONTAINER_RUNTIME)' unless runtime

    runtime
  end

  # Write the inputs of resolve_iso_packages.sh for one bolt_pulp3_config.yaml
  def write_inputs(config, dir)
    rpms = []
    groups = []
    streams = []
    excludes = []
    repos = +''
    config.each do |name, section|
      rpms += (section['rpms'] || []).map { |r| r['name'] }
      groups += (section['packagegroups'] || []).map { |g| g['id'] }
      streams += (section['modules'] || []).map { |m| m['stream'] }
      excludes += section['exclude_rpms'] || []
      # file:// sections are the DVD; the container's own repositories stand in for it
      next if section['url'].start_with?('file://')

      repos << "[iso-#{name}]\nname=#{name}\nbaseurl=#{section['url']}\nenabled=1\ngpgcheck=0\n\n"
    end
    File.write(File.join(dir, 'rpms.txt'), rpms.uniq.map { |r| "#{r}\n" }.join)
    File.write(File.join(dir, 'groups.txt'), groups.uniq.map { |g| "#{g}\n" }.join)
    File.write(File.join(dir, 'modules.txt'), streams.uniq.map { |m| "#{m}\n" }.join)
    File.write(File.join(dir, 'excludes.txt'), excludes.uniq.map { |x| "#{x}\n" }.join)
    File.write(File.join(dir, 'extra.repo'), repos)
    FileUtils.touch(File.join(dir, 'crb')) if config.key?('CRB')
  end

  # Returns { packages:, provides:, no_match: } for the ISO of `release`
  def resolve(release)
    work = File.join(StackHelper.work_dir, 'iso_packages', release)
    indir = File.join(work, 'in')
    outdir = File.join(work, 'out')
    FileUtils.rm_rf(work)
    FileUtils.mkdir_p([indir, outdir])
    write_inputs(YAML.safe_load_file(config_file(release)), indir)

    cmd = [
      container_runtime, 'run', '--rm', '--security-opt', 'label=disable',
      '-v', "#{indir}:/in:ro", '-v', "#{outdir}:/out",
      '-v', "#{File.join(__dir__, 'resolve_iso_packages.sh')}:/resolve.sh:ro",
      "docker.io/library/oraclelinux:#{release}", 'bash', '/resolve.sh'
    ]
    out, status = Open3.capture2e(*cmd)
    raise "Resolving the EL#{release} ISO package list failed:\n#{out}" unless status.success?

    ['packages', 'provides', 'no_match'].to_h do |f|
      [f.to_sym, File.readlines(File.join(outdir, "#{f}.txt"), chomp: true).reject(&:empty?)]
    end
  end

  def profiles
    lib = File.join(StackHelper.moduledir, 'compliance_engine', 'lib')
    $LOAD_PATH.unshift(lib) unless $LOAD_PATH.include?(lib)
    require 'compliance_engine'
    data = ComplianceEngine::Data.new
    data.open_environment(StackHelper.moduledir)
    data.profiles.keys.sort
  end

  # Names of the packages a catalog installs with an RPM provider
  def catalog_packages(catalog)
    catalog.resources.select { |r| r.type == 'Package' }.filter_map do |r|
      next if ['absent', 'purged'].include?(r[:ensure].to_s)
      next if r[:provider] && !RPM_PROVIDERS.include?(r[:provider].to_s)

      (r[:name] || r.title).to_s.sub(%r{\.(x86_64|noarch|i686)\z}, '')
    end
  end

  # Returns [{ package => [profiles] }, compile errors]
  def profile_packages(facts)
    packages = Hash.new { |h, k| h[k] = [] }
    errors = []
    profiles.each do |profile|
      StackCatalogs.build_environment('simp', 'compliance_engine::enforcement' => [profile])
      Puppet.lookup(:environments).clear_all
      catalog, error, = StackCatalogs.compile('simp', facts)
      if catalog.nil?
        errors << "#{profile}: #{error}"
        next
      end
      catalog_packages(catalog).uniq.each { |p| packages[p] << profile }
    end
    [packages, errors]
  end
end

describe "ISO packages with Puppetfile.#{StackHelper.puppetfile}" do
  before(:all) do
    unless File.directory?(StackCatalogs.skeleton_env)
      raise "No simp-environment-skeleton at #{StackHelper.skeleton_dir}; run `rake stack:skeleton` first"
    end

    if StackHelper.installed_modules.empty?
      raise "Nothing installed in #{StackHelper.moduledir}; run `rake stack:install` first"
    end

    StackCatalogs.init_puppet
  end

  StackIsoPackages.releases.each do |release|
    context "on the EL#{release} ISO" do
      before(:all) do
        @iso = StackIsoPackages.resolve(release)
        facts = StackCatalogs.os_facts('OracleLinux', [release]).values.first
        raise "No OracleLinux #{release} facts" unless facts

        @packages, @errors = StackIsoPackages.profile_packages(facts)
      end

      it 'lists only packages that the repositories have' do
        expect(@iso[:no_match]).to be_empty,
          "#{StackIsoPackages.config_file(release)} lists packages that the Oracle Linux #{release} " \
          "repositories don't have, which fails the ISO build:\n  #{@iso[:no_match].join("\n  ")}"
      end

      it 'compiles the simp scenario with each compliance profile' do
        expect(@errors).to be_empty, "Compile errors:\n  #{@errors.join("\n  ")}"
      end

      it 'provides every package the compliance profiles install' do
        available = @iso[:packages] + @iso[:provides]
        missing = @packages.reject { |p, _| available.include?(p) || StackIsoPackages.allowed?(p, release) }
        expect(missing).to be_empty,
          "The EL#{release} ISO doesn't provide these packages; add them to " \
          "#{StackIsoPackages.config_file(release).delete_prefix("#{StackHelper::BASE_DIR}/")}:\n  " +
          missing.map { |p, profiles| "#{p} (#{profiles.join(', ')})" }.join("\n  ")
      end
    end
  end
end
# rubocop:enable RSpec/BeforeAfterAll, RSpec/InstanceVariable
