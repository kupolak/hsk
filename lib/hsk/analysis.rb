# frozen_string_literal: true

module HSK
  # What a text asks of a reader: its words and characters by HSK level, the words outside the lists, and the
  # lowest level at which a reader knows enough of it (by default 90% of the running words).
  class Analysis
    attr_reader :tokens, :standard

    def initialize(text, standard: HSK.standard, coverage: 0.9)
      @standard, @coverage = standard, coverage
      @tokens = Tokenizer.tokenize(text)
    end

    def words = tokens.select(&:han?)

    # { level => running words of that level }, with nil for words outside the lists.
    def levels
      words.map { |token| token.entry&.level(standard) }.tally.sort_by { |level, _| level || 99 }.to_h
    end

    # Share of running words a reader of each level knows: { 1 => 0.42, 2 => 0.61, ... }.
    def coverage
      total = words.length.to_f
      top = standard == :old ? 6 : 7
      (1..top).to_h { |level| [level, total.zero? ? 0.0 : words.count { |token| (token.entry&.level(standard) || 99) <= level } / total] }
    end

    # The lowest level whose words cover enough of the text, or nil when even the top level does not.
    def level = coverage.find { |_, share| share >= @coverage }&.first

    # Distinct words outside the lists or above a level.
    def unknown(above: nil)
      words.select { |token| (level = token.entry&.level(standard)).nil? || (above && level > above) }.map(&:text).uniq
    end

    def characters
      chars = words.flat_map { |token| token.text.chars }
      chars.map { |char| Dictionary.character_level(char, standard:) }.tally.sort_by { |level, _| level || 99 }.to_h
    end

    def to_h
      { standard:, level:, words: words.length, distinct: words.map(&:text).uniq.length, levels:, characters:,
        coverage: coverage.transform_values { |share| share.round(3) }, unknown: unknown }
    end
  end
end
