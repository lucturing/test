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
class PartnerOffer < ApplicationRecord
  scope :active, -> { where(active: true) }
end
