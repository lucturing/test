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
    RSpec.shared_examples 'is happy unless a negative indicator is recorded' do
      it 'returns true' do
        expect(subject.likely_happy_camper?).to be true
      end

      context 'user has negative experience indicators' do
        before do
          params =
            if (0..1).to_a.sample.zero?
              { card_decline_percent: 3 }
            else
              { support_comment_30_day_count: 11 }
            end
          subject.update(params)
        end

        it 'returns false' do
          expect(subject.likely_happy_camper?).to be false
        end
      end
    end

    context 'bank has not had data calculated for it yet' do
      it 'does not crash' do
        bank_profile.destroy!
        expect(subject.likely_happy_camper?).to be false
      end
    end

    context 'user is not engaged with Zeta' do
      it 'returns false' do
        expect(subject.likely_happy_camper?).to be false
      end
    end

    context 'user is a more frequent than average spender with Zeta' do
      before { subject.update(monthly_avg_tx_count: 6) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'user is a higher than average spender with Zeta' do
      before { subject.update(monthly_avg_card_spend: 151_00) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'user has sufficient direct deposits' do
      before { subject.update(dd_tx_30_day_count: 2) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'user has successfully sent a wire' do
      before { subject.update(sent_wire_count: 1) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'user has tagged a fair few transactions' do
      before { subject.update(spend_from_tx_count: 11) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'reserves more for their bills than average' do
      before { subject.update(current_bill_reserve_balance: 11_00) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end

    context 'saves more in their goals than average' do
      before { subject.update(total_goal_balance: 101_00) }

      it_behaves_like 'is happy unless a negative indicator is recorded'
    end
  end
end
