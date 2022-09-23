# == Schema Information
#
# Table name: engagement_profiles
#
#  id                           :bigint           not null, primary key
#  card_decline_percent         :integer          default(0)
#  current_bill_reserve_balance :integer          default(0)
#  dd_tx_30_day_count           :integer          default(0)
#  first_vip_interest_paid_at   :datetime
#  monthly_avg_card_spend       :integer          default(0)
#  monthly_avg_tx_count         :float            default(0.0)
#  sent_wire_count              :integer          default(0)
#  source_type                  :string
#  spend_from_tx_count          :integer          default(0)
#  support_comment_30_day_count :integer          default(0)
#  total_goal_balance           :integer          default(0)
#  created_at                   :datetime         not null
#  updated_at                   :datetime         not null
#  source_id                    :bigint
#
# Indexes
#
#  index_engagement_profiles_on_source  (source_type,source_id)
#
require 'rails_helper'

RSpec.describe EngagementProfile, type: :model do
  pending "add some examples to (or delete) #{__FILE__}"
end
