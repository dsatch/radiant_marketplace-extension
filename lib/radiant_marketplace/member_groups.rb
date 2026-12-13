require "date"

module RadiantMarketplace
  # The reader groups whose members may use the marketplace, kept in the
  # marketplace.member_group_ids setting as a list of group ids, such as
  # "229, 31". A reader in any of them may place adverts, and only their
  # adverts are shown.
  #
  # This replaces the two group ids the membership manager kept for the
  # marketplace (stnz.fft_marketplace_group_id and stnz.st_group_id);
  # from_old_settings turns those into the new setting when the port runs.
  class MemberGroups
    SETTING = "marketplace.member_group_ids".freeze
    OLD_SETTINGS = %w[stnz.fft_marketplace_group_id stnz.st_group_id].freeze

    attr_reader :ids

    # Reads the setting's value: ids separated by commas or spaces. Blanks
    # and zeros (an unset Radiant setting reads as 0) are ignored.
    def self.from_setting(value)
      new(value.to_s.split(/[\s,]+/).reject(&:empty?).map { |id| Integer(id, 10) })
    rescue ArgumentError
      raise ArgumentError, "#{SETTING} must be group ids separated by commas, not #{value.inspect}"
    end

    # The new setting's value, from the old settings' values.
    def self.from_old_settings(values)
      new(Array(values).map(&:to_i)).to_setting
    end

    def initialize(ids)
      @ids = ids.map(&:to_i).reject(&:zero?).uniq.freeze
    end

    def to_setting = ids.join(", ")
    def empty? = ids.empty?

    # Whether a reader in these groups may place adverts.
    def member?(reader_group_ids)
      !(Array(reader_group_ids).map(&:to_i) & ids).empty?
    end

    # Whether an advert is shown: it hasn't expired, or it's a company
    # listing, which doesn't, and its owner is still in a member group.
    def shows_advert?(expires_on:, company_listing:, owner_group_ids:, today: Date.today)
      (company_listing || (!expires_on.nil? && expires_on > today)) && member?(owner_group_ids)
    end

    # What a reader outside the groups is told, naming the groups joined
    # by "or", since belonging to any one of them is enough.
    def not_a_member_message(group_names)
      names = Array(group_names).map(&:to_s).reject(&:empty?)
      groups = names.empty? ? "a marketplace member group" : names.join(" or ")
      "Sorry, but you must belong to #{groups}"
    end
  end
end
