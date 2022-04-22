# == Schema Information
#
# Table name: partner_offers
#
#  id          :bigint           not null, primary key
#  active      :boolean          default(TRUE), not null
#  body        :text             not null
#  cta_copy    :string
#  cta_url     :string
#  description :string           not null
#  image_url   :string
#  position    :integer
#  title       :string           not null
#  created_at  :datetime         not null
#  updated_at  :datetime         not null
#
# Indexes
#
#  index_partner_offers_on_active_and_position  (active,position)
#
FactoryBot.define do
  factory :partner_offer do
    title { 'MyString' }
    description { 'MyString' }
    image_url { 'MyString' }
    body { 'MyText' }
    cta_url { 'MyString' }
    cta_copy { 'MyString' }
    active { true }
    position { 1 }
  end
end
