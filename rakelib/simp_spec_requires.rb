# frozen_string_literal: true

require 'json'

# Generates the dependency blocks of the `simp` metapackage spec
# (src/assets/simp/build/simp.spec) from Puppetfile.pinned and metadata.json,
# so that the metapackage always matches the release pins.
#
# The spec marks each generated block with a pair of comment lines:
#
#   # BEGIN GENERATED <block> ...
#   # END GENERATED <block>
#
# Everything outside the markers (Obsoletes, scriptlets, %changelog) is
# maintained by hand.
#
# Blocks:
# * core    - the `simp` package: every module in metadata.json's
#             dependencies, required at its pinned version or later and
#             recommended below the upper bound of its metadata.json range
#             (or below its next major version, if the range has none)
# * tooling - the `simp` package: the pinned assets (simp-cli, the
#             skeletons, ...), recommended from their pinned version up to
#             their next major version
# * extras  - the `simp-extras` package: simp-adapter, plus every other
#             pinned module, required at its pinned version or later
module SimpSpecRequires
  class Error < StandardError; end

  BLOCKS = ['core', 'tooling', 'extras'].freeze

  # RPM packages built from each Puppetfile entry under src/assets.  An asset
  # that isn't listed here fails generation, so that a new asset is a
  # deliberate decision.
  ASSET_PACKAGES = {
    'rubygem-rubygem_simp_cli' => ['rubygem-simp-cli', 'rubygem-simp-cli-doc'],
    'simp-adapter' => ['simp-adapter'],
    'simp-environment' => ['simp-environment-skeleton'],
    'simp-gpgkeys' => ['simp-gpgkeys'],
    'simp-rsync_data' => ['simp-rsync-skeleton'],
    'simp-simp_selinux_policy' => ['simp-selinux-policy'],
    'simp-utils' => ['simp-utils'],
    'simp-vendored_r10k' => ['simp-vendored-r10k'],
  }.freeze

  # Versions for entries that are pinned to a `:ref` or `:branch` rather than
  # a release tag: Puppetfile name => the pinned ref and the version in that
  # ref's metadata.json.  Generation fails if the Puppetfile pins a different
  # ref, so moving the ref means checking its metadata.json version and
  # updating both values here.  Remove an entry once its module is pinned to
  # a tag.
  VERSION_OVERRIDES = {
    # Unreleased fixes on main that the Sicura Windows modules need
    'ayohrling-local_security_policy' => { ref: 'f8d90f51fb647ed09c7330152e86ad9fec9c95a9', version: '2.2.0' },
    # Upstream never tagged a release; this commit is the Forge 1.0.1 release
    'fervid-auditpol' => { ref: '478c51d2f2eee6cadc5dc78a1fa8353e59ab88f1', version: '1.0.1' },
    # Pinned to a commit until 0.4.0 is tagged
    'simp-nm' => { ref: '485b7b3ce4cf35bba0f2c62188c50c364405db80', version: '0.4.0' },
  }.freeze

  # Puppetfile `mod` options that the generator understands
  MOD_OPTIONS = [:git, :tag, :branch, :ref].freeze

  ASSETS_DIR = 'src/assets'
  MODULES_DIR = 'src/puppet/modules'

  # Reads the `mod` entries of a Puppetfile, recording the `moduledir` that
  # each one is installed under.
  #
  # This deliberately accepts only the subset of the r10k Puppetfile DSL that
  # simp-core uses (`moduledir`, and `mod` with `:git` plus one of `:tag`,
  # `:branch` or `:ref`), and fails on anything else, rather than guessing
  # what an unfamiliar entry means for the spec.  r10k's own parser doesn't
  # expose whether a ref is a tag through its public API.
  class PuppetfileReader
    attr_reader :entries

    def initialize(path)
      @path = path
      @entries = []
      @moduledir = nil
      instance_eval(File.read(path), path)
    end

    def moduledir(dir)
      @moduledir = dir
    end

    def forge(*); end

    def mod(name, opts = {})
      unless opts.is_a?(Hash)
        raise Error, "#{@path}: mod '#{name}' must use :git with :tag, :branch or :ref (Forge-style entries aren't supported)"
      end

      unknown = opts.keys - MOD_OPTIONS
      raise Error, "#{@path}: mod '#{name}' uses unsupported options #{unknown.inspect}" unless unknown.empty?

      if @entries.any? { |e| e[:name] == name }
        raise Error, "#{@path}: mod '#{name}' is listed more than once"
      end

      @entries << { name: name, moduledir: @moduledir, opts: opts }
    end

    def method_missing(method, *_args)
      raise Error, "#{@path}: unsupported Puppetfile directive '#{method}'"
    end

    def respond_to_missing?(*)
      false
    end
  end

  module_function

  def begin_marker(block)
    "# BEGIN GENERATED #{block}: run `bundle exec rake simp_spec:update`; do not edit by hand"
  end

  def end_marker(block)
    "# END GENERATED #{block}"
  end

  # Returns the version that a Puppetfile entry pins
  def pinned_version(entry)
    name = entry[:name]
    tag = entry[:opts][:tag]
    override = VERSION_OVERRIDES[name]

    if tag
      raise Error, "#{name} is pinned to tag '#{tag}'; remove its entry from VERSION_OVERRIDES" if override

      # The version must be the whole tag, after an optional prefix that
      # ends in a non-digit ('v1.2.3', 'simp-6.1.0'), so that a tag such as
      # '6.6.0.1' fails instead of yielding '6.0.1'
      version = tag[%r{(?:\A|[^\d.])(\d+\.\d+\.\d+)\z}, 1]
      raise Error, "Can't find a version in the tag '#{tag}' of #{name}" unless version

      return version
    end

    ref = entry[:opts][:ref] || entry[:opts][:branch]
    unless override
      raise Error, "#{name} isn't pinned to a release tag; pin it to a tag or add it to VERSION_OVERRIDES"
    end

    unless override[:ref] == ref
      raise Error, "#{name} is pinned to '#{ref}', but VERSION_OVERRIDES describes '#{override[:ref]}'; " \
                   'set its ref and the version in that ref\'s metadata.json'
    end

    override[:version]
  end

  def next_major(version)
    "#{version.split('.').first.to_i + 1}.0.0"
  end

  # Pads a version to three parts ('5.0' => '5.0.0')
  def full_version(version)
    (version.split('.') + ['0', '0']).first(3).join('.')
  end

  # Returns the constraints of a metadata.json version_requirement as
  # [operator, version] pairs, accepting the forms metadata-json-lint does:
  # '>= 1.2.0 < 2.0.0', '>= 1.2 < 2', '1.2.3' and '1.x' / '1.2.x'
  def parse_requirement(requirement)
    req = requirement.strip

    if (m = req.match(%r{\A(\d+)(?:\.(\d+))?\.x\z}))
      lower = [m[1], m[2] || '0', '0'].join('.')
      upper = m[2] ? "#{m[1]}.#{m[2].to_i + 1}.0" : "#{m[1].to_i + 1}.0.0"
      return [['>=', lower], ['<', upper]]
    end

    version_re = %r{(>=|<=|>|<|=)?\s*(\d+(?:\.\d+){0,2})}
    constraints = req.scan(version_re)
    if constraints.empty? || !req.gsub(version_re, '').strip.empty?
      raise Error, "Can't parse the version requirement '#{requirement}'"
    end

    constraints.map { |op, v| [op || '=', full_version(v)] }
  end

  # Returns true if version satisfies a metadata.json version_requirement
  def satisfies?(version, requirement)
    constraints = parse_requirement(requirement).map { |op, v| "#{op} #{v}" }
    Gem::Requirement.new(constraints).satisfied_by?(Gem::Version.new(version))
  end

  # Returns the 'Recommends' constraint for a core module: the upper bound
  # of its metadata.json range, or its next major version if there is none
  def recommended_ceiling(version, requirement)
    upper = requirement && parse_requirement(requirement).find { |op, _| op.start_with?('<') }
    upper ? upper.join(' ') : "< #{next_major(version)}"
  end

  # Returns a Hash of block name => Array of spec lines
  def generate(puppetfile, metadata_json)
    entries = PuppetfileReader.new(puppetfile).entries
    dependencies = JSON.parse(File.read(metadata_json)).fetch('dependencies', [])

    modules = entries.select { |e| e[:moduledir] == MODULES_DIR }.to_h { |e| [e[:name], e] }
    assets = entries.select { |e| e[:moduledir] == ASSETS_DIR }

    core = {}
    dependencies.each do |dep|
      name = dep['name'].tr('/', '-')
      entry = modules[name]
      raise Error, "metadata.json depends on #{dep['name']}, which isn't in #{File.basename(puppetfile)}" unless entry

      version = pinned_version(entry)
      if dep['version_requirement'] && !satisfies?(version, dep['version_requirement'])
        raise Error, "#{name} is pinned to #{version}, outside metadata.json's '#{dep['version_requirement']}'"
      end

      core["pupmod-#{name}"] = [version, recommended_ceiling(version, dep['version_requirement'])]
    end

    tooling = {}
    assets.each do |entry|
      packages = ASSET_PACKAGES[entry[:name]]
      raise Error, "No RPM package names for the asset #{entry[:name]}; add it to ASSET_PACKAGES" unless packages

      version = pinned_version(entry)
      packages.each { |pkg| tooling[pkg] = version }
    end

    extras = {}
    modules.each do |name, entry|
      pkg = "pupmod-#{name}"
      extras[pkg] = pinned_version(entry) unless core.key?(pkg)
    end

    adapter = tooling['simp-adapter']
    raise Error, "#{File.basename(puppetfile)} doesn't pin simp-adapter" unless adapter

    {
      'core' => core.sort.flat_map do |pkg, (version, ceiling)|
        ["Requires: #{pkg} >= #{version}", "Recommends: #{pkg} #{ceiling}"]
      end,
      'tooling' => tooling.sort.map do |pkg, version|
        "Recommends: #{pkg} >= #{version}, #{pkg} < #{next_major(version)}"
      end,
      'extras' => [
        "Requires: simp-adapter >= #{adapter}",
        "Recommends: simp-adapter < #{next_major(adapter)}",
      ] + extras.sort.map { |pkg, version| "Requires: #{pkg} >= #{version}" },
    }
  end

  # Returns spec_content with each generated block replaced.  Only the lines
  # between the markers change: every other line, including its line ending
  # and the presence of a final newline, is kept as it is.  Generated lines
  # use the line ending of their BEGIN marker.
  def update(spec_content, blocks)
    lines = spec_content.lines
    bare = lines.map(&:chomp)

    BLOCKS.each do |block|
      first = bare.index(begin_marker(block))
      last = bare.index(end_marker(block))
      unless first && last && first < last &&
             bare.count(begin_marker(block)) == 1 && bare.count(end_marker(block)) == 1
        raise Error, "simp.spec needs exactly one '#{begin_marker(block)}' line followed by one '#{end_marker(block)}' line"
      end

      eol = lines[first][bare[first].length..]
      generated = blocks.fetch(block).map { |line| line + eol }
      lines[(first + 1)...last] = generated
      bare[(first + 1)...last] = generated.map(&:chomp)
    end

    lines.join
  end

  # Returns the regenerated content of the spec file under base_dir
  def regenerate(base_dir)
    spec_file = File.join(base_dir, 'src', 'assets', 'simp', 'build', 'simp.spec')
    blocks = generate(File.join(base_dir, 'Puppetfile.pinned'), File.join(base_dir, 'metadata.json'))

    [spec_file, update(File.read(spec_file), blocks)]
  end
end
