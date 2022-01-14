# == Schema Information
#
# Table name: referral_links
#
#  id                :bigint           not null, primary key
#  deactivated_at    :datetime
#  flag_level        :string
#  flagged_at        :datetime
#  owner_type        :string           not null
#  slug              :string           not null
#  created_at        :datetime         not null
#  updated_at        :datetime         not null
#  owner_id          :integer          not null
#  referral_offer_id :integer          not null
#
# Indexes
#
#  by_deactivated_for_owner_idx                     (owner_id,owner_type,deactivated_at)
#  index_referral_links_on_owner_id_and_owner_type  (owner_id,owner_type)
#  index_referral_links_on_referral_offer_id        (referral_offer_id)
#  index_referral_links_on_slug                     (slug) UNIQUE
#
FactoryBot.define do
  factory :referral_link do
    referral_offer_id { 1 }
    owner_id { 1 }
    owner_type { "MyString" }
    slug { "MyString" }
    deactivated_at { "2022-01-14 15:15:35" }
    flagged_at { "2022-01-14 15:15:35" }
    flag_level { "MyString" }
  end
end
