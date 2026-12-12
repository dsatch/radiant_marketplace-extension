module RadiantMarketplace
  # The marketplace's seven lists. Each one's heading and items can be
  # changed; which lists there are, and the advert columns they fill, can't.
  #
  # Regions fill the member's region, not a column on the advert.
  class OptionLists
    KEYS = %w[categories regions timber_species timber_for_sale buyer_of supplier_of services].freeze

    # Today's lists from the Advert model, so a site that doesn't change
    # them sees no difference. Two items in Supplier of are renamed, as
    # listed in ChoiceRenames: "logs" is now "Logs" and "Structural
    # Glulam" is now "Structural glulam".
    DEFAULTS = {
      "categories" => ["Category", ["supplier of", "timber for sale", "buyer of", "services"]],
      "regions" => ["Region", ["Northland", "Auckland", "Waikato", "Bay of Plenty", "Gisborne", "Hawkes Bay",
                               "Wanganui / Manawatu / Wairarapa", "Taranaki", "Wellington", "Tasman",
                               "Marlborough", "Canterbury", "West Coast", "Otago", "Southland"]],
      "timber_species" => ["Timber species", %w[Cypress Macrocarpa Redwood Eucalypt Southern\ beech Totara Kahikatea
                                                Rimu Matai Blackwood Kauri Cedar Paulownia Poplar Oak Elm Rata Spruce
                                                Tawa London\ plane Sycamore Larch Tulipwood Walnut Ash]],
      "timber_for_sale" => ["Timber for sale", ["Green sawn ungraded timber", "Seasoned ungraded timber",
                                                "Profiled and dressed ungraded timber", "Structural graded timber",
                                                "Flooring timber - graded", "Timber for glue laminating - graded",
                                                "Decking timber - graded", "Cladding timber - graded", "Sleepers",
                                                "Timber for furniture/joinery - graded", "Slabs",
                                                "Panelling timber - graded", "Mouldings and architraves - graded",
                                                "Timber for structural glulam - graded"]],
      "buyer_of" => ["Buyer of", ["Timber", "Logs", "Standing trees", "Firewood"]],
      "supplier_of" => ["Supplier of", ["Timber", "Logs", "Sawmills", "Machinery", "Firewood", "Trees",
                                        "Structural glulam", "Glue-laminated timber panels", "Outdoor furniture",
                                        "Indoor furniture/cabinet/joinery", "Panelling/sarking", "Benchtops", "Trusses"]],
      "services" => ["Services", ["Logging and harvesting", "Log brokerage", "Log transport", "Timber transport",
                                  "Sawmilling service", "Kiln drying service", "Machining and profiling",
                                  "Glue laminating", "Construction and building", "Registered architect", "Design",
                                  "Structural engineer", "Stress grading", "Timber merchant",
                                  "Floor laying and installation", "Floor sanding and repairs", "Decking installation",
                                  "Interior joinery furniture and fitouts", "Exterior joinery and furniture",
                                  "Manufacturing", "Retailer", "Cabinetmaking", "Resawing",
                                  "Sustainable Forest Management plans and permits"]]
    }.freeze

    def self.defaults
      new(DEFAULTS.to_h { |key, (heading, items)| [key, OptionList.new(key:, heading:, items:)] })
    end

    # Builds the lists from stored settings, such as
    # { "regions" => { "heading" => "State", "items" => [...] } }.
    # A list that isn't stored keeps its default.
    def self.from_h(stored)
      stored = stored.to_h.transform_keys(&:to_s)
      unknown = stored.keys - KEYS
      raise ArgumentError, "unknown marketplace lists: #{unknown.join(', ')}" if unknown.any?
      defaults.then do |lists|
        stored.reduce(lists) do |result, (key, value)|
          value = value.to_h.transform_keys(&:to_s)
          result.update(key, heading: value.fetch("heading", result[key].heading), items: value.fetch("items", result[key].items))
        end
      end
    end

    def initialize(lists)
      missing = KEYS - lists.keys
      raise ArgumentError, "missing marketplace lists: #{missing.join(', ')}" if missing.any?
      @lists = lists.slice(*KEYS).freeze
    end

    def [](key)
      @lists.fetch(key.to_s) { raise ArgumentError, "#{key.inspect} is not a marketplace list" }
    end

    def each(&) = @lists.values.each(&)
    include Enumerable

    # The lists to show in forms and the browse menu.
    def visible = select { |list| !list.empty? }

    # The browse menu's "Supplier of / Buyer of" list: both lists merged,
    # each item capitalised as the old menu did (Ruby's capitalize, which
    # also lowercases the rest), and repeats removed.
    def buyer_or_supplier_of
      (self[:buyer_of].items + self[:supplier_of].items).map(&:capitalize).uniq
    end

    # A copy with one list's heading or items changed.
    def update(key, heading: self[key].heading, items: self[key].items)
      OptionLists.new(@lists.merge(key.to_s => OptionList.new(key:, heading:, items:)))
    end

    def to_h
      @lists.transform_values { |list| { "heading" => list.heading, "items" => list.items } }
    end

    def ==(other) = other.is_a?(OptionLists) && other.to_h == to_h
  end
end
