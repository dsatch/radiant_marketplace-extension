require "test_helper"

class MemberGroupsTest < Minitest::Test
  include RadiantMarketplace

  TODAY = Date.new(2026, 12, 13)

  def groups = MemberGroups.from_setting("229, 31")

  def test_reads_the_setting
    assert_equal [229, 31], groups.ids
    assert_equal [229, 31], MemberGroups.from_setting("229 31,,229").ids
    assert_equal [], MemberGroups.from_setting(nil).ids
    assert_equal [], MemberGroups.from_setting("0").ids
    assert_equal "229, 31", groups.to_setting
    assert_raises(ArgumentError) { MemberGroups.from_setting("229, FFT") }
  end

  def test_the_old_settings_become_the_new_one
    assert_equal "229, 31", MemberGroups.from_old_settings(["229", "31"])
    assert_equal "229", MemberGroups.from_old_settings(["229", "0"])
    assert_equal "229", MemberGroups.from_old_settings(["229", "229"])
  end

  # The old rule: (current_reader.group_ids & [fft_id, st_id]).empty? refuses.
  def test_a_reader_in_any_member_group_may_advertise
    assert groups.member?([5, 229])
    assert groups.member?([31])
    assert groups.member?(["31"])
    refute groups.member?([5, 6])
    refute groups.member?([])
    refute MemberGroups.from_setting("").member?([229])
  end

  # The old not_expired scope: (expires_on > today OR is_company_listing)
  # AND the owner is in one of the groups.
  def test_which_adverts_show
    shows = ->(expires_on, company_listing, owner_group_ids) do
      groups.shows_advert?(expires_on:, company_listing:, owner_group_ids:, today: TODAY)
    end
    assert shows.(TODAY + 1, false, [229])
    refute shows.(TODAY, false, [229]), "an advert expiring today is hidden"
    refute shows.(TODAY - 1, false, [31])
    refute shows.(nil, false, [229])
    assert shows.(nil, true, [31]), "company listings don't expire"
    assert shows.(TODAY - 30, true, [229])
    refute shows.(TODAY + 1, false, [5]), "hidden once the owner leaves the groups"
    refute shows.(nil, true, [])
  end

  def test_the_refusal_names_the_groups
    assert_equal "Sorry, but you must belong to Farm Forestry Timbers",
                 groups.not_a_member_message(["Farm Forestry Timbers"])
    assert_equal "Sorry, but you must belong to Farm Forestry Timbers or Specialty Timbers",
                 groups.not_a_member_message(["Farm Forestry Timbers", "Specialty Timbers"])
    assert_equal "Sorry, but you must belong to A or B or C", groups.not_a_member_message(%w[A B C])
    assert_equal "Sorry, but you must belong to a marketplace member group", groups.not_a_member_message([])
  end
end
