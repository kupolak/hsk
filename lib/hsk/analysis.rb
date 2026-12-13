# frozen_string_literal: true

module HSK
  # What a text asks of a reader: its words and characters by HSK level, the words outside the lists, and the
  # lowest level at which a reader knows enough of it (by default 90% of the running words).
  class Analysis
    attr_reader :tokens, :standard

    def initialize(text, standard: HSK.standard, coverage: 0.9)
      @standard, @coverage = Dictionary.key(standard).to_sym, coverage
      @tokens = Tokenizer.tokenize(text)
    end

    def words = @words ||= tokens.select(&:han?)

    # { level => running words of that level }, with nil for words outside the lists.
    def levels
      words.map { |token| token.entry&.level(standard) }.tally.sort_by { |level, _| level || 99 }.to_h
    end

    # Share of running words a reader of each level knows: { 1 => 0.42, 2 => 0.61, ... }.
    def coverage
      counts = levels
      total = words.length.to_f
      (1..(standard == :old ? 6 : 7)).to_h do |top|
        [top, total.zero? ? 0.0 : counts.sum { |level, n| level && level <= top ? n : 0 } / total]
      end
    end

    # The lowest level whose words cover enough of the text, or nil when even the top level does not.
    def level = coverage.find { |_, share| share >= @coverage }&.first

    # Distinct words outside the lists or above a level.
    def unknown(above: nil)
      words.select { |token| (level = token.entry&.level(standard)).nil? || (above && level > above) }.map(&:text).uniq
    end

    # { level => running characters of that level }, nil for characters in no listed word.
    def characters
      words.flat_map { |token| token.text.chars }.map { |char| Dictionary.character_level(char, standard:) }
           .tally.sort_by { |level, _| level || 99 }.to_h
    end

    def to_h
      { standard:, level:, words: words.length, distinct: words.map(&:text).uniq.length, levels:, characters:,
        coverage: coverage.transform_values { |share| share.round(3) }, unknown: }
    end
  end
end
