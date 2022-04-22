# == Schema Information
#
# Table name: partner_offer_analytics
#
#  id               :bigint           not null, primary key
#  data             :jsonb            not null
#  duuid            :string
#  ip_address       :string
#  name             :string           not null
#  processed_at     :datetime
#  source           :string
#  target           :string
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#  partner_offer_id :integer
#  user_id          :integer          not null
#
# Indexes
#
#  index_partner_offer_analytics_on_name              (name)
#  index_partner_offer_analytics_on_partner_offer_id  (partner_offer_id)
#  index_partner_offer_analytics_on_user_id           (user_id)
#
require 'rails_helper'

RSpec.describe PartnerOfferAnalytic, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
