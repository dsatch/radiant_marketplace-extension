module RadiantMarketplace
  # Items renamed in the default lists, and the step the port runs once to
  # rename them in existing adverts, so no advert loses a choice when it is
  # next saved. The Rails engine's data migration reads each advert's
  # serialized column (an array of strings) and stores the result of
  # ChoiceRenames.apply.
  module ChoiceRenames
    RENAMES = {
      "supplier_of" => {
        "logs" => "Logs",
        "Structural Glulam" => "Structural glulam"
      }
    }.freeze

    # The advert's choices for one list, with old names replaced by new ones.
    # Order is kept; if an advert somehow has both names, it keeps one.
    # Columns with no renames, and empty values, come back unchanged.
    def self.apply(column, choices)
      renames = RENAMES[column.to_s]
      return choices if renames.nil? || choices.nil?
      Array(choices).map { |choice| renames.fetch(choice, choice) }.uniq
    end

    def self.changes?(column, choices)
      apply(column, choices) != choices
    end
  end
end
