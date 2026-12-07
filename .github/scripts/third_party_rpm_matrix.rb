#!/usr/bin/env ruby
# frozen_string_literal: true

# Print the third-party modules pinned in Puppetfile.pinned as a JSON array,
# for the matrix in .github/workflows/release_third_party_rpms.yml.
#
# A third-party module is one under `moduledir 'src/puppet/modules'` whose
# author (the part of its name before the first '-') isn't `simp`, mirrored at
# https://github.com/simp/<repo> and pinned with `:tag` or `:ref`.
#
# Each entry has the module's `name`, its mirror `repo`, the `ref` to check
# out, and its pinned `tag`. A module pinned with `:ref` has no `tag`; the
# workflow resolves its `ref` to a commit and releases it as `simp-<version>`.
#
# Usage: third_party_rpm_matrix.rb [PUPPETFILE] [MODULE ...]
#
# With MODULE names, print only those, and fail if any of them isn't a pinned
# third-party module.

require 'json'

# Evaluates a Puppetfile, recording each `mod` and the `moduledir` it's under.
class PinnedPuppetfile
  attr_reader :modules

  def initialize(path)
    @modules = []
    @moduledir = nil
    instance_eval(File.read(path), path)
  end

  def forge(*); end

  def moduledir(dir)
    @moduledir = dir
  end

  def mod(name, opts = {})
    @modules << opts.merge(name: name, moduledir: @moduledir)
  end
end

puppetfile = ARGV.shift || 'Puppetfile.pinned'
wanted = ARGV.flat_map { |arg| arg.split(%r{[\s,]+}) }.reject(&:empty?)

third_party = PinnedPuppetfile.new(puppetfile).modules.filter_map do |m|
  next unless m[:moduledir] == 'src/puppet/modules'
  next if m[:name].split('-', 2).first == 'simp'

  repo = m[:git].to_s[%r{\Ahttps://github\.com/simp/([^/]+?)(?:\.git)?/?\z}, 1]
  raise "#{m[:name]}: :git isn't a github.com/simp repository: #{m[:git].inspect}" unless repo
  raise "#{m[:name]}: pinned without :tag or :ref" unless m[:tag] || m[:ref]

  if m[:tag]
    { 'name' => m[:name], 'repo' => repo, 'ref' => "refs/tags/#{m[:tag]}", 'tag' => m[:tag] }
  else
    { 'name' => m[:name], 'repo' => repo, 'ref' => m[:ref], 'tag' => nil }
  end
end

unless wanted.empty?
  unknown = wanted - third_party.map { |m| m['name'] }
  raise "Not a third-party module in #{puppetfile}: #{unknown.join(', ')}" unless unknown.empty?

  third_party.select! { |m| wanted.include?(m['name']) }
end

raise "No third-party modules found in #{puppetfile}" if third_party.empty?

puts JSON.generate(third_party)
