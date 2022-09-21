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
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:bank) { account.bank }
  let!(:bank_profile) do
    create :engagement_profile,
           source: bank,
           total_goal_balance: 100_00,
           current_bill_reserve_balance: 10_00,
           monthly_avg_tx_count: 5,
           monthly_avg_card_spend: 150_00
  end
  subject { create :engagement_profile, source: user }

  describe '#likely_happy_camper?' do
    context 'user is not engaged with Zeta' do
      it 'returns false' do
        expect(subject.likely_happy_camper?).to be false
      end
    end

    context 'user is a more frequent than average spender with Zeta' do
      before { subject.update(monthly_avg_tx_count: 6) }

      it 'returns true' do
        expect(subject.likely_happy_camper?).to be true
      end

      context 'user has negative experience indicators' do
        before { subject.update(support_comment_30_day_count: 11) }

        it 'returns false' do
          expect(subject.likely_happy_camper?).to be false
        end
      end
    end
  end
end
