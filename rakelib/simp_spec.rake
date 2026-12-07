require 'tempfile'
require_relative 'simp_spec_requires'

namespace :simp_spec do
  desc <<~DESC
    Regenerate the dependency blocks of src/assets/simp/build/simp.spec

    Rewrites the lines between each '# BEGIN GENERATED' and '# END GENERATED'
    marker from Puppetfile.pinned and metadata.json.  Run this after changing
    either file.
  DESC
  task :update do
    base_dir = File.dirname(__dir__)
    spec_file, content = SimpSpecRequires.regenerate(base_dir)

    if File.read(spec_file) == content
      puts "#{spec_file} is up to date"
    else
      File.write(spec_file, content)
      puts "Updated #{spec_file}"
    end
  rescue SimpSpecRequires::Error => e
    abort "simp_spec:update: #{e.message}"
  end
end

namespace :check do
  desc <<~DESC
    Fail if the dependency blocks of src/assets/simp/build/simp.spec don't
    match Puppetfile.pinned and metadata.json
  DESC
  task :simp_spec do
    base_dir = File.dirname(__dir__)
    spec_file, content = SimpSpecRequires.regenerate(base_dir)

    unless File.read(spec_file) == content
      Tempfile.create('simp.spec') do |tmp|
        tmp.write(content)
        tmp.flush
        system('diff', '-u', '--label', 'simp.spec (current)', '--label', 'simp.spec (expected)', spec_file, tmp.path)
      end

      abort "\ncheck:simp_spec: simp.spec is out of date; run `bundle exec rake simp_spec:update` and commit the result"
    end

    puts 'simp.spec matches Puppetfile.pinned and metadata.json'
  rescue SimpSpecRequires::Error => e
    abort "check:simp_spec: #{e.message}"
  end
end
