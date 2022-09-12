require 'rails_helper'

RSpec.describe Engagement::UserCalculator do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:partner) { user.partners.first }

  subject { described_class.new(user: user) }

  describe '#calculate' do
    it 'does not crash' do
      expect { subject.calculate }.to_not raise_error
    end
  end

  describe '#monthly_avg_card_spend' do
    let(:user_card) { create :card, user: user, account: account }
    let(:partner_card) { create :card, user: partner, account: account }

    context 'for a user with no transactions' do
      it 'returns 0' do
        expect(subject.monthly_avg_card_spend).to eq 0
      end
    end

    context 'for a user with transactions this month' do
      let!(:card_txes) do
        create_list :tran,
                    4,
                    :posted_card,
                    owner: user,
                    card: user_card,
                    account: account,
                    amount_in_cents: -2_00
      end
      let!(:partner_card_txes) do
        create_list :tran,
                    2,
                    :posted_card,
                    owner: partner,
                    card: partner_card,
                    account: account,
                    amount_in_cents: -7_21
      end
      let!(:other_txes) { create_list :tran, 4, account: account }

      it 'returns this months spend divided by max of past 6 months or months account has been open' do
        expect(subject.monthly_avg_card_spend).to eq 8_00 / 6
      end
    end

    context 'for a user with transactions over several months' do
      it 'looks at the last 6 months of history to calculate average'
    end
    context 'for a user with gaps in their transaction history'
  end

  describe '#support_comment_30_day_count' do
    context 'user has sent no messages' do
      it 'returns 0' do
        expect(subject.support_comment_30_day_count).to eq 0
      end
    end

    context 'user has sent user-to-user messages' do
      let!(:convo) do
        create(
          :conversation,
          subject: 'Meep morp',
          code: Conversation::GENERAL_CODE,
          users: [user, partner]
        ).tap do |convo|
          create_list :comment,
                      3,
                      conversation: convo,
                      creator: user,
                      body: 'hi'
          create :comment,
                 conversation: convo,
                 creator: partner,
                 body: 'omg what'
        end
      end

      it 'returns 0' do
        expect(subject.support_comment_30_day_count).to eq 0
      end
    end

    context 'user has sent concierge a few messages in the past month and earlier' do
      let!(:convo) do
        create(
          :conversation,
          subject: 'Meep morp',
          code: Conversation::SUPPORT_CODE,
          users: [user]
        ).tap do |convo|
          create_list :comment,
                      2,
                      conversation: convo,
                      creator: user,
                      created_at: 2.months.ago,
                      body: 'old comments'
          create_list :comment,
                      3,
                      conversation: convo,
                      creator: user,
                      body: 'hi again frendo'
        end
      end

      it 'returns the count of comments within the past 30 days' do
        expect(subject.support_comment_30_day_count).to eq 3
      end
    end
  end
end
