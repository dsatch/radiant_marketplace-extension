require "yaml"

module RadiantMarketplace
  # How an advert's choices are kept in its columns: a YAML list, as the old
  # extension kept them, so searches still find the words in them. Reading
  # is forgiving: some old columns held only 255 characters, so a long list
  # could be cut short, and adverts older than 2017 may still have plain
  # text, separated by commas or bars.
  module Choices
    module_function

    def dump(choices) = YAML.dump(tidy(choices))

    def load(text)
      return [] if text.nil? || text.strip.empty?

      value = YAML.safe_load(text, permitted_classes: [Symbol])
      value = value.split(/[,|]/) if value.is_a?(String)
      tidy(value)
    rescue Psych::Exception
      tidy(text.scan(/^\s*- (.+)$/).flatten.map { |line| line.strip.gsub(/\A(["'])(.*?)\1?\z/, '\2') })
    end

    def tidy(choices)
      return [] if choices.is_a?(Hash)

      Array(choices).flatten.compact.map { |choice| choice.to_s.strip }.reject(&:empty?).uniq
    end
  end
end
