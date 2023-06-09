# == Schema Information
#
# Table name: referral_links
#
#  id                    :bigint           not null, primary key
#  admin_note            :string
#  consumed_at           :datetime
#  deactivated_at        :datetime
#  flag_level            :string
#  flagged_at            :datetime
#  last_snoozed_at       :datetime
#  max_conversion_count  :integer
#  owner_type            :string           not null
#  previously_flagged_at :datetime
#  slug                  :string           not null
#  snooze_until          :datetime
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  owner_id              :integer          not null
#  referral_offer_id     :integer          not null
#  team_id               :integer
#
# Indexes
#
#  by_deactivated_for_owner_idx                            (owner_id,owner_type,deactivated_at)
#  index_referral_links_on_consumed_at_and_deactivated_at  (consumed_at,deactivated_at)
#  index_referral_links_on_deactivated_at                  (deactivated_at)
#  index_referral_links_on_flagged_at                      (flagged_at)
#  index_referral_links_on_owner_id_and_owner_type         (owner_id,owner_type)
#  index_referral_links_on_owner_id_and_team_id            (owner_id,team_id) UNIQUE WHERE (team_id IS NOT NULL)
#  index_referral_links_on_referral_offer_id               (referral_offer_id)
#  index_referral_links_on_slug                            (slug) UNIQUE
#
FactoryBot.define do
  factory :referral_link do
    association(:referral_offer)
    association(:owner, factory: :user)
    slug { SecureRandom.hex(3) }

    trait :deactivated do
      deactivated_at { Time.current }
    end
  end
end
