# frozen_string_literal: true

require "json"

module HSK
  # The HSK word lists: every word of HSK 2.0 (:old, levels 1-6), of the HSK 3.0 standard of 2021 (:new) and of the
  # HSK 3.0 syllabus of 2025 (:newest), both 1-7 where 7 is the 7-9 band. Loaded once, on first use.
  # Words are found by their simplified or traditional form.
  module Dictionary
    DATA = File.expand_path("data/words.json", __dir__)
    STANDARDS = %i[new old newest].freeze
    KEYS = STANDARDS.map(&:to_s).freeze
    MUTEX = Mutex.new

    # A listed word. forms pairs each reading with its meanings, the HSK reading first.
    Entry = Struct.new(:word, :levels, :forms, :traditional, :pos, :frequency, keyword_init: true) do
      def level(standard = HSK.standard) = levels[Dictionary.key(standard)]
      def pinyin = forms.map(&:first)
      def meanings = forms.first.last
    end

    class << self
      # The data's name of a standard; an unknown one raises.
      def key(standard)
        return standard.to_s if KEYS.include?(standard.to_s)

        raise ArgumentError, "unknown HSK standard #{standard.inspect}, use #{STANDARDS.map(&:inspect).join(', ')}"
      end

      # The entry of a word (simplified or traditional), or nil.
      def lookup(word)
        load!
        key = word.to_s.strip
        @words[key] || @words[@traditional[key]]
      end

      def level(word, standard: HSK.standard) = lookup(word)&.level(standard)
      def pinyin(word) = lookup(word)&.pinyin&.first
      def include?(word) = !lookup(word).nil?

      # The lowest level of a word that uses the character (simplified or traditional): when a learner meets it.
      def character_level(char, standard: HSK.standard)
        load!
        @characters[key(standard)][char.to_s[0]]
      end

      # Every word of a level, most frequent first.
      def words(level, standard: HSK.standard)
        load!
        @words.values.select { |entry| entry.level(standard) == level }.sort_by { |entry| entry.frequency || Float::INFINITY }
      end

      # The longest word in the lists, in characters: how far the tokenizer looks ahead.
      def longest
        load!
        @longest
      end

      private

      def load!
        return if @words

        MUTEX.synchronize do
          next if @words

          words = JSON.parse(File.read(DATA, encoding: Encoding::UTF_8)).to_h do |word, row|
            [word, Entry.new(word:, levels: row["l"], forms: row["f"], traditional: row["t"], pos: row["pos"], frequency: row["q"])]
          end
          @traditional = words.each_value.with_object({}) { |entry, index| entry.traditional.each { |form| index[form] ||= entry.word } }
          @characters = KEYS.to_h { |standard| [standard, characters(words, standard)] }
          @longest = (words.keys + @traditional.keys).map(&:length).max
          @words = words
        end
      end

      def characters(words, standard)
        words.each_value.with_object({}) do |entry, index|
          next unless (level = entry.levels[standard])

          [entry.word, *entry.traditional].join.each_char { |char| index[char] = [index[char], level].compact.min if char.match?(HSK::HAN) }
        end
      end
    end
  end
end
