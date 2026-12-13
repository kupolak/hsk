# frozen_string_literal: true

module HSK
  # Words of a text a learner of a level does not know yet, as Anki-ready TSV: word, pinyin, meaning, level.
  module Anki
    def self.tsv(text, above:, standard: HSK.standard)
      Analysis.new(text, standard:).words.filter_map(&:entry).uniq(&:word).select { |entry| entry.level(standard).to_i > above }
              .map { |entry| [entry.word, entry.pinyin.first, entry.meanings.first(3).join("; "), "HSK#{HSK.label(entry.level(standard))}"].join("\t") }
              .join("\n")
    end
  end
end
