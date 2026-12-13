# frozen_string_literal: true

require "json"

module HSK
  # The HSK word lists (drkameleon/complete-hsk-vocabulary): every word of HSK 2.0 ("old", levels 1-6),
  # HSK 3.0 ("new", 1-7 where 7 is the 7-9 band) and its revision ("newest"). Loaded once, on first use.
  # Words are found by their simplified or traditional form.
  module Dictionary
    DATA = File.expand_path("data/words.json", __dir__)
    STANDARDS = %i[new old newest].freeze
    MUTEX = Mutex.new

    Entry = Struct.new(:word, :levels, :pinyin, :meanings, :traditional, :pos, :frequency, keyword_init: true) do
      def level(standard = HSK.standard) = levels[standard.to_s]
    end

    class << self
      # The entry of a word (simplified or traditional), or nil.
      def lookup(word)
        load!
        key = word.to_s.strip
        @words[key] || @words[@traditional[key]]
      end

      def level(word, standard: HSK.standard) = lookup(word)&.level(standard)
      def pinyin(word) = lookup(word)&.pinyin&.first
      def include?(word) = !lookup(word).nil?

      # The lowest level of a word that uses the character: when a learner of that level meets it.
      def character_level(char, standard: HSK.standard)
        load!
        @characters[standard.to_s][char.to_s[0]]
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

          words = JSON.parse(File.read(DATA)).to_h do |word, row|
            [word, Entry.new(word:, levels: row["l"], pinyin: row["p"], meanings: row["m"], traditional: row["t"], pos: row["pos"], frequency: row["q"])]
          end
          @traditional = words.each_value.with_object({}) { |entry, index| entry.traditional.each { |form| index[form] ||= entry.word } }
          @characters = STANDARDS.to_h { |standard| [standard.to_s, characters(words, standard)] }
          @longest = (words.keys + @traditional.keys).map(&:length).max
          @words = words
        end
      end

      def characters(words, standard)
        words.each_value.with_object({}) do |entry, index|
          next unless (level = entry.level(standard))

          entry.word.each_char { |char| index[char] = [index[char], level].compact.min if char.match?(HSK::HAN) }
        end
      end
    end
  end
end
