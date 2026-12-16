require 'tmpdir'
require_relative '../../rakelib/puppetfile_sync'

describe PuppetfileSync do
  around(:each) do |example|
    Dir.mktmpdir do |dir|
      @dir = dir
      example.run
    end
  end

  let(:pinned) do
    write('Puppetfile.pinned', <<~PUPPETFILE)
      moduledir 'src/puppet/modules'

      mod 'puppet-snmp',
        :git => 'https://github.com/simp/pupmod-voxpupuli-snmp',
        :tag => 'v8.1.0'

      mod 'puppet-yum',
        :git => 'https://github.com/simp/pupmod-voxpupuli-yum',
        :tag => 'v8.5.2'

      mod 'fervid-auditpol',
        :git => 'https://github.com/simp/pupmod-fervidus-auditpol',
        :ref => 'abc123'

      mod 'simp-aide',
        :git => 'https://github.com/simp/pupmod-simp-aide',
        :tag => '9.1.4'
    PUPPETFILE
  end

  let(:branches_content) do
    <<~PUPPETFILE
      # A comment that mentions :tag => 'v7.3.0'
      moduledir 'src/puppet/modules'

      mod 'simp-aide',
        :git => 'https://github.com/simp/pupmod-simp-aide',
        :branch => 'master'

      mod 'puppet-yum',
        :git => 'https://github.com/simp/pupmod-voxpupuli-yum',
        :tag => 'v8.5.2'

      mod 'puppet-snmp',
        :git => 'https://github.com/simp/pupmod-voxpupuli-snmp',
        :tag => 'v7.3.0'

      mod 'fervid-auditpol',
        :git => 'https://github.com/simp/pupmod-fervidus-auditpol',
        :tag => 'v7.3.0'
    PUPPETFILE
  end

  let(:branches) { write('Puppetfile.branches', branches_content) }

  def write(name, content)
    File.join(@dir, name).tap { |path| File.write(path, content) }
  end

  it 'reports only the fixed entries that differ from their pins' do
    expect(described_class.drift(pinned, branches)).to eq(
      'puppet-snmp' => { from: [:tag, 'v7.3.0'], to: [:tag, 'v8.1.0'] },
      'fervid-auditpol' => { from: [:tag, 'v7.3.0'], to: [:ref, 'abc123'] },
    )
  end

  it 'changes only the drifted entries' do
    expected = branches_content
               .sub("snmp',\n  :tag => 'v7.3.0'", "snmp',\n  :tag => 'v8.1.0'")
               .sub("auditpol',\n  :tag => 'v7.3.0'", "auditpol',\n  :ref => 'abc123'")

    expect(described_class.sync(pinned, branches)).to eq expected
  end

  it 'leaves a file that already matches unchanged' do
    File.write(branches, described_class.sync(pinned, branches))

    expect(described_class.drift(pinned, branches)).to be_empty
    expect(described_class.sync(pinned, branches)).to eq File.read(branches)
  end

  it 'fails when a fixed entry has no pin' do
    File.write(branches, "mod 'puppet-extra',\n  :git => 'https://example.com/extra',\n  :tag => 'v1.0.0'\n")

    expect { described_class.sync(pinned, branches) }.to raise_error(PuppetfileSync::Error, %r{puppet-extra is fixed to v1.0.0})
  end
end
