require 'rails_helper'

RSpec.describe Canary::Monitors::Cards::LimitAdjustmentChecker do
  let!(:eligible_account) { create(:account, initially_funded_at: 3.days.ago) }
  let!(:eligible_account_2) do
    create(:account, first_direct_deposit_at: 3.days.ago)
  end
  let!(:ineligible_account) do
    create(:account, initially_funded_at: 3.hours.ago)
  end

  let!(:maladjusted_card) do
    create :card,
           :virtual,
           :activated,
           :with_limit,
           daily_limit: 0,
           account: eligible_account
  end

  let!(:adjusted_card) do
    create :card,
           :virtual,
           :activated,
           :with_limit,
           daily_limit: 100_00,
           account: eligible_account
  end

  let!(:maladjusted_card_2) do
    create :card,
           :virtual,
           :activated,
           :with_limit,
           daily_limit: 0,
           account: eligible_account_2
  end

  let!(:ineligible_account_card) do
    create :card,
           :virtual,
           :activated,
           :with_limit,
           daily_limit: 0,
           account: ineligible_account
  end

  let!(:ineligible_physical_card) do
    create :card,
           :physical,
           :activated,
           :with_limit,
           daily_limit: 0,
           account: eligible_account_2
  end

  describe 'process' do
    it 'creates an error log' do
      expect { subject.process }.to change { ErrorLog.count }.by(1)
      expect(ErrorLog.last).to have_attributes(
        message: 'Virtual Card limits need adjusting',
        data: {
          'ids' => [maladjusted_card.id, maladjusted_card_2.id]
        }
      )
    end
  end
end
