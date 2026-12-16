# frozen_string_literal: true

require_relative 'simp_spec_requires'

# Keeps the external modules in Puppetfile.branches at the versions that
# Puppetfile.pinned pins.
#
# Puppetfile.branches tracks a branch for each SIMP component, but fixes
# external modules to the version intended for the next release, with a :tag
# or :ref.  Those entries must match Puppetfile.pinned.  Entries that track
# a :branch are left alone.
module PuppetfileSync
  class Error < StandardError; end

  FIXED = [:tag, :ref].freeze

  module_function

  # Returns the entries of `branches` that are fixed to a different :tag or
  # :ref than in `pinned`: name => { from: [kind, value], to: [kind, value] }
  def drift(pinned, branches)
    pins = entries(pinned)

    entries(branches).each_with_object({}) do |(name, opts), result|
      from = fixed(opts)
      next unless from

      to = fixed(pins.fetch(name, {}))
      raise Error, "#{name} is fixed to #{from.last} in #{File.basename(branches)}, but has no :tag or :ref in #{File.basename(pinned)}" unless to

      result[name] = { from: from, to: to } unless from == to
    end
  end

  # Returns the content of `branches` with every drifted entry moved to its
  # pin.  Nothing else in the file changes.
  def sync(pinned, branches)
    content = File.read(branches)

    drift(pinned, branches).each do |name, change|
      kind, value = change[:from]
      new_kind, new_value = change[:to]
      pattern = %r{(?<entry>^mod\s+(?<q1>['"])#{Regexp.escape(name)}\k<q1>,(?:(?!^mod\s).)*?):#{kind}(?<arrow>\s*=>\s*)(?<q2>['"])#{Regexp.escape(value)}\k<q2>}m
      updated = content.sub(pattern, "\\k<entry>:#{new_kind}\\k<arrow>\\k<q2>#{new_value}\\k<q2>")
      raise Error, "couldn't find the :#{kind} of #{name} in #{File.basename(branches)}" if updated == content

      content = updated
    end

    content
  end

  def entries(path)
    SimpSpecRequires::PuppetfileReader.new(path).entries.to_h { |e| [e[:name], e[:opts]] }
  rescue SimpSpecRequires::Error => e
    raise Error, e.message
  end

  def fixed(opts)
    opts.find { |kind, _| FIXED.include?(kind) }
  end
end
