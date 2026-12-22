module RadiantMarketplace
  # A list a site has changed. One it hasn't isn't stored, and keeps its
  # default.
  class List < ActiveRecord::Base
    self.table_name = "marketplace_lists"

    validates :key, inclusion: { in: OptionLists::KEYS }, uniqueness: true
    validate :check_list

    def self.all_lists
      OptionLists.from_h(all.to_h { |list| [list.key, { "heading" => list.heading, "items" => list.item_lines }] })
    end

    def self.for(key)
      raise ActiveRecord::RecordNotFound unless OptionLists::KEYS.include?(key)

      default = OptionLists.defaults[key]
      find_by(key:) || new(key:, heading: default.heading, items: default.items.join("\n"))
    end

    def item_lines = items.to_s.lines.map(&:strip).reject(&:empty?)
    def to_param = key

    private

    def check_list
      OptionList.new(key:, heading:, items: item_lines)
    rescue ArgumentError => e
      errors.add(:base, e.message.upcase_first)
    end
  end
end
