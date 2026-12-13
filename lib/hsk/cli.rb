# frozen_string_literal: true

require "json"
require "optparse"

module HSK
  # hsk analyze|pinyin|lookup|export [options] <text, file or ->
  module CLI
    COMMANDS = %w[analyze pinyin lookup export].freeze

    def self.run(args = ARGV, out: $stdout)
      options = { format: :text, standard: HSK.standard, above: 3 }
      OptionParser.new do |opts|
        opts.banner = "Usage: hsk [#{COMMANDS.join('|')}] [options] <text, file or - for stdin>"
        opts.on("-f", "--format FORMAT", %i[text json html]) { |value| options[:format] = value }
        opts.on("-s", "--standard STANDARD", Dictionary::STANDARDS) { |value| options[:standard] = value }
        opts.on("-a", "--above LEVEL", Integer, "export: words above this level") { |value| options[:above] = value }
        opts.on("-v", "--version") { return out.puts(VERSION) || 0 }
      end.parse!(args)
    rescue OptionParser::ParseError => error
      warn "hsk: #{error.message}"
      return 2
    else
      command = COMMANDS.include?(args.first) ? args.shift : "analyze"
      input = read(args)
      out.puts(output(command, input, options))
      0
    end

    def self.read(args)
      return $stdin.read if args.empty? || args == ["-"]
      return File.read(args.first) if args.length == 1 && File.file?(args.first)

      args.join(" ")
    end

    def self.output(command, input, options)
      case command
      when "pinyin" then Pinyin.annotate(input, format: options[:format] == :html ? :html : :text)
      when "export" then Anki.tsv(input, above: options[:above], standard: options[:standard])
      when "lookup"
        entries = Tokenizer.tokenize(input.strip).filter_map(&:entry).uniq(&:word)
        options[:format] == :json ? JSON.pretty_generate(entries.map(&:to_h)) : entries.map { |e| "#{e.word}  #{e.pinyin.join(', ')}  HSK #{e.levels.map { |s, l| "#{s} #{l}" }.join(', ')}\n  #{e.meanings.first(4).join('; ')}" }.join("\n")
      else
        result = Analysis.new(input, standard: options[:standard])
        options[:format] == :json ? JSON.pretty_generate(result.to_h) : report(result)
      end
    end

    def self.report(result)
      data = result.to_h
      ["HSK (#{data[:standard]}): #{data[:level] ? "level #{data[:level]}" : 'above the top level'}",
       "Words: #{data[:words]} (#{data[:distinct]} distinct)",
       "By level: #{data[:levels].map { |level, n| "#{level || '-'}: #{n}" }.join(', ')}",
       "Coverage: #{data[:coverage].map { |level, share| "#{level}: #{(share * 100).round}%" }.join(', ')}",
       ("Outside the lists: #{data[:unknown].first(20).join(' ')}" unless data[:unknown].empty?)].compact.join("\n")
    end
  end
end
