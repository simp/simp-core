require 'json'
require 'tmpdir'
require_relative '../../rakelib/simp_spec_requires'

describe SimpSpecRequires do
  around(:each) do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      example.run
    end
  end

  let(:assets) do
    <<~PUPPETFILE
      moduledir 'src'

      mod 'simp-doc',
        :git => 'https://github.com/simp/simp-doc',
        :branch => 'master'

      moduledir 'src/assets'

      mod 'rubygem-rubygem_simp_cli',
        :git => 'https://github.com/simp/rubygem-simp-cli',
        :tag => '8.0.0'

      mod 'simp-adapter',
        :git => 'https://github.com/simp/simp-adapter',
        :tag => '2.1.1'
    PUPPETFILE
  end

  let(:modules) do
    <<~PUPPETFILE
      moduledir 'src/puppet/modules'

      mod 'puppet-systemd',
        :git => 'https://github.com/simp/pupmod-voxpupuli-systemd',
        :tag => 'v7.1.0'

      mod 'simp-vox_selinux',
        :git => 'https://github.com/simp/pupmod-voxpupuli-selinux',
        :tag => 'simp-6.1.0'

      mod 'simp-aide',
        :git => 'https://github.com/simp/pupmod-simp-aide',
        :tag => '9.0.0'
    PUPPETFILE
  end

  let(:dependencies) do
    [
      { 'name' => 'puppet/systemd', 'version_requirement' => '>= 7.1.0 < 8.0.0' },
      { 'name' => 'simp-vox_selinux', 'version_requirement' => '>= 6.0.0 < 7.0.0' },
    ]
  end

  def generate(puppetfile = assets + modules, deps = dependencies)
    File.write(File.join(@dir, 'Puppetfile.pinned'), puppetfile)
    File.write(File.join(@dir, 'metadata.json'), JSON.generate('dependencies' => deps))
    described_class.generate(File.join(@dir, 'Puppetfile.pinned'), File.join(@dir, 'metadata.json'))
  end

  it 'requires the core modules at their pins and recommends below the next major' do
    expect(generate['core']).to eq [
      'Requires: pupmod-puppet-systemd >= 7.1.0',
      'Recommends: pupmod-puppet-systemd < 8.0.0',
      'Requires: pupmod-simp-vox_selinux >= 6.1.0',
      'Recommends: pupmod-simp-vox_selinux < 7.0.0',
    ]
  end

  it 'recommends the pinned assets under their RPM names' do
    expect(generate['tooling']).to eq [
      'Recommends: rubygem-simp-cli >= 8.0.0, rubygem-simp-cli < 9.0.0',
      'Recommends: rubygem-simp-cli-doc >= 8.0.0, rubygem-simp-cli-doc < 9.0.0',
      'Recommends: simp-adapter >= 2.1.1, simp-adapter < 3.0.0',
    ]
  end

  it 'requires simp-adapter and the remaining modules in simp-extras' do
    expect(generate['extras']).to eq [
      'Requires: simp-adapter >= 2.1.1',
      'Recommends: simp-adapter < 3.0.0',
      'Requires: pupmod-simp-aide >= 9.0.0',
    ]
  end

  it 'uses the upper bound of the metadata.json range as the core ceiling' do
    deps = [{ 'name' => 'puppet/systemd', 'version_requirement' => '>= 7.1.0 < 9.0.0' }]

    expect(generate(assets + modules, deps)['core']).to include('Recommends: pupmod-puppet-systemd < 9.0.0')
  end

  it 'falls back to the next major version when the range has no upper bound' do
    deps = [{ 'name' => 'puppet/systemd', 'version_requirement' => '>= 7.1.0' }]

    expect(generate(assets + modules, deps)['core']).to include('Recommends: pupmod-puppet-systemd < 8.0.0')
  end

  it 'accepts two-part and .x version requirements' do
    deps = [
      { 'name' => 'puppet/systemd', 'version_requirement' => '>= 7.0 < 8' },
      { 'name' => 'simp-vox_selinux', 'version_requirement' => '6.x' },
    ]

    expect(generate(assets + modules, deps)['core']).to include(
      'Recommends: pupmod-puppet-systemd < 8.0.0',
      'Recommends: pupmod-simp-vox_selinux < 7.0.0',
    )
  end

  context 'with a module pinned to a ref' do
    before(:each) do
      stub_const('SimpSpecRequires::VERSION_OVERRIDES', 'simp-foo' => { ref: 'abc123', version: '1.0.0' })
    end

    def foo(kind, ref)
      <<~PUPPETFILE

        mod 'simp-foo',
          :git => 'https://github.com/simp/pupmod-simp-foo',
          :#{kind} => '#{ref}'
      PUPPETFILE
    end

    it 'uses its VERSION_OVERRIDES entry' do
      expect(generate(assets + modules + foo('ref', 'abc123'))['extras']).to include('Requires: pupmod-simp-foo >= 1.0.0')
    end

    it 'fails when the Puppetfile pins a different ref than the override' do
      expect { generate(assets + modules + foo('ref', 'def456')) }.to raise_error(SimpSpecRequires::Error, %r{pinned to 'def456', but VERSION_OVERRIDES describes 'abc123'})
    end

    it 'fails on an override for a module that is pinned to a tag' do
      expect { generate(assets + modules + foo('tag', '1.0.0')) }.to raise_error(SimpSpecRequires::Error, %r{remove its entry from VERSION_OVERRIDES})
    end
  end

  it 'fails on a tag with more than three version parts' do
    puppetfile = modules.sub("'9.0.0'", "'6.6.0.1'")

    expect { generate(assets + puppetfile) }.to raise_error(SimpSpecRequires::Error, %r{Can't find a version in the tag '6.6.0.1'})
  end

  it 'fails on a Forge-style mod entry' do
    expect { generate(assets + modules + "\nmod 'puppetlabs-stdlib', '9.7.0'\n") }.to raise_error(SimpSpecRequires::Error, %r{Forge-style})
  end

  it 'fails on an unsupported mod option' do
    puppetfile = modules.sub(":tag => '9.0.0'", ":tag => '9.0.0',\n  :install_path => 'elsewhere'")

    expect { generate(assets + puppetfile) }.to raise_error(SimpSpecRequires::Error, %r{unsupported options \[:install_path\]})
  end

  it 'fails on a module listed twice' do
    puppetfile = modules + <<~PUPPETFILE

      mod 'simp-aide',
        :git => 'https://github.com/simp/pupmod-simp-aide',
        :tag => '9.1.0'
    PUPPETFILE

    expect { generate(assets + puppetfile) }.to raise_error(SimpSpecRequires::Error, %r{mod 'simp-aide' is listed more than once})
  end

  it 'fails on a module pinned to a branch without an override' do
    puppetfile = modules + <<~PUPPETFILE

      mod 'simp-foo',
        :git => 'https://github.com/simp/pupmod-simp-foo',
        :branch => 'master'
    PUPPETFILE

    expect { generate(assets + puppetfile) }.to raise_error(SimpSpecRequires::Error, %r{simp-foo isn't pinned to a release tag})
  end

  it 'fails on an asset without RPM package names' do
    puppetfile = assets + <<~PUPPETFILE

      mod 'simp-new_asset',
        :git => 'https://github.com/simp/simp-new-asset',
        :tag => '1.0.0'
    PUPPETFILE

    expect { generate(puppetfile + modules) }.to raise_error(SimpSpecRequires::Error, %r{add it to ASSET_PACKAGES})
  end

  it 'fails on a dependency that is not pinned' do
    deps = dependencies + [{ 'name' => 'simp/missing', 'version_requirement' => '>= 1.0.0 < 2.0.0' }]

    expect { generate(assets + modules, deps) }.to raise_error(SimpSpecRequires::Error, %r{simp/missing, which isn't in Puppetfile.pinned})
  end

  it 'fails on a pin outside the metadata.json range' do
    deps = [{ 'name' => 'puppet/systemd', 'version_requirement' => '>= 6.0.0 < 7.0.0' }]

    expect { generate(assets + modules, deps) }.to raise_error(SimpSpecRequires::Error, %r{pinned to 7.1.0, outside})
  end

  describe '.update' do
    let(:spec) do
      <<~SPEC
        Name: simp
        #{described_class.begin_marker('core')}
        Requires: old
        #{described_class.end_marker('core')}
        Obsoletes: kept
        #{described_class.begin_marker('tooling')}
        #{described_class.end_marker('tooling')}
        %package extras
        #{described_class.begin_marker('extras')}
        Requires: old-extra
        #{described_class.end_marker('extras')}
        %changelog
      SPEC
    end

    let(:blocks) { { 'core' => ['Requires: a'], 'tooling' => ['Recommends: b'], 'extras' => ['Requires: c'] } }

    it 'replaces only the lines between the markers' do
      expect(described_class.update(spec, blocks)).to eq <<~SPEC
        Name: simp
        #{described_class.begin_marker('core')}
        Requires: a
        #{described_class.end_marker('core')}
        Obsoletes: kept
        #{described_class.begin_marker('tooling')}
        Recommends: b
        #{described_class.end_marker('tooling')}
        %package extras
        #{described_class.begin_marker('extras')}
        Requires: c
        #{described_class.end_marker('extras')}
        %changelog
      SPEC
    end

    it 'is idempotent' do
      once = described_class.update(spec, blocks)
      expect(described_class.update(once, blocks)).to eq once
    end

    it 'keeps CRLF line endings and a missing final newline outside the markers' do
      crlf = spec.gsub("\n", "\r\n").chomp("\r\n")
      result = described_class.update(crlf, blocks)

      expect(result).to include("Obsoletes: kept\r\n", "Requires: a\r\n")
      expect(result).to end_with('%changelog')
      expect(described_class.update(result, blocks)).to eq result
    end

    it 'fails when a marker is missing' do
      broken = spec.sub("#{described_class.end_marker('tooling')}\n", '')
      expect { described_class.update(broken, blocks) }.to raise_error(SimpSpecRequires::Error, %r{GENERATED tooling})
    end
  end
end
