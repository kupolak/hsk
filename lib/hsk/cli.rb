# frozen_string_literal: true

require "json"
require "optparse"

module HSK
  # hsk analyze|pinyin|lookup|export [options] <text, file or ->
  module CLI
    COMMANDS = %w[analyze pinyin lookup export].freeze

    def self.run(args = ARGV, out: $stdout)
      options = { format: :text, standard: HSK.standard, above: 3 }
      parser = OptionParser.new do |opts|
        opts.banner = "Usage: hsk [#{COMMANDS.join('|')}] [options] <text, file or - for stdin>"
        opts.on("-f", "--format FORMAT", %i[text json html], "text (default), json; html for pinyin") { |value| options[:format] = value }
        opts.on("-s", "--standard STANDARD", Dictionary::STANDARDS, "new (default), newest or old") { |value| options[:standard] = value }
        opts.on("-a", "--above LEVEL", Integer, "export: words above this level (default 3)") { |value| options[:above] = value }
        opts.on("-v", "--version") { return out.puts(VERSION) || 0 }
      end
      parser.parse!(args)
    rescue OptionParser::ParseError => error
      warn "hsk: #{error.message}"
      2
    else
      command = COMMANDS.include?(args.first) ? args.shift : "analyze"
      return warn(parser.help) || 2 if args.empty? && $stdin.tty?

      input = read(args).force_encoding(Encoding::UTF_8)
      return warn("hsk: the input is not UTF-8") || 1 unless input.valid_encoding?

      text = output(command, input, options)
      return warn("hsk: no HSK words in #{input.strip[0, 40]}") || 1 unless text

      out.puts(text) unless text.empty?
      0
    end

    def self.read(args)
      return $stdin.read if args.empty? || args == ["-"]
      return File.binread(args.first) if args.length == 1 && File.file?(args.first)

      args.join(" ")
    end

    def self.output(command, input, options)
      case command
      when "pinyin" then Pinyin.annotate(input, format: options[:format] == :html ? :html : :text)
      when "export" then Anki.tsv(input, above: options[:above], standard: options[:standard])
      when "lookup"
        entries = Tokenizer.tokenize(input).filter_map(&:entry).uniq(&:word)
        return if entries.empty?

        options[:format] == :json ? JSON.pretty_generate(entries.map(&:to_h)) : entries.map { |entry| describe(entry) }.join("\n")
      else
        data = Analysis.new(input, standard: options[:standard]).to_h
        data = data.to_h { |key, value| [key, value.is_a?(Hash) ? value.transform_keys { |level| level || "outside" } : value] }
        options[:format] == :json ? JSON.pretty_generate(data) : report(data)
      end
    end

    def self.describe(entry)
      script = " (#{entry.traditional.join(', ')})" unless entry.traditional.empty?
      levels = entry.levels.map { |standard, level| "#{standard} #{HSK.label(level)}" }.join(", ")
      ["#{entry.word}#{script}  HSK #{levels}", *entry.forms.map { |pinyin, meanings| "  #{pinyin}: #{meanings.first(4).join('; ')}" }].join("\n")
    end

    def self.report(data)
      ["HSK (#{data[:standard]}): #{data[:level] ? "level #{HSK.label(data[:level])}" : 'above the top level'}",
       "Words: #{data[:words]} (#{data[:distinct]} distinct)",
       "By level: #{data[:levels].map { |level, n| "#{level.is_a?(Integer) ? HSK.label(level) : level}: #{n}" }.join(', ')}",
       "Coverage: #{data[:coverage].map { |level, share| "#{HSK.label(level)}: #{(share * 100).round}%" }.join(', ')}",
       ("Outside the lists: #{data[:unknown].first(20).join(' ')}" unless data[:unknown].empty?)].compact.join("\n")
    end
  end
end
