module RadiantMarketplace
  # One of the marketplace's lists, such as timber species or regions: a
  # heading and the items members can choose from. An empty list is hidden.
  OptionList = Data.define(:key, :heading, :items) do
    def initialize(key:, heading:, items: [])
      heading = heading.to_s.strip
      raise ArgumentError, "the #{key} list needs a heading" if heading.empty?
      items = items.map { |item| item.to_s.strip }.reject(&:empty?)
      duplicates = items.tally.select { |_, count| count > 1 }.keys
      raise ArgumentError, "the #{heading} list has #{duplicates.join(', ')} more than once" if duplicates.any?
      super(key: key.to_s, heading:, items: items.freeze)
    end

    def empty? = items.empty?
    def include?(item) = items.include?(item)

    # The choices an advert keeps when it is saved: anything no longer in
    # the list is dropped.
    def keep(chosen)
      Array(chosen).select { |item| include?(item) }
    end
  end
end
