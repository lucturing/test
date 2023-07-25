require 'rails_helper'

RSpec.describe PaySomeone::Query do
  let!(:user) { create :user, :with_partner }
  let!(:account) do
    create(:account, :miser, owners: [user, user.onboarding_partner])
  end
  let!(:other_account) do
    create(:account, owners: [user, user.onboarding_partner])
  end
  let!(:individual_account) do
    create(:account, :individual, owners: [user.onboarding_partner])
  end
  let(:filter) { 'upcoming' }

  subject { described_class.new(user: user, filter: filter, account: account) }

  describe '#results' do
    context 'with no data' do
      let(:xfer) { nil }

      it 'returns the expected object' do
        expect(subject.results).to eq []
      end
    end

    context 'with data' do
      let(:counterparty) { create(:counterparty, creator: user) }
      let!(:xfer) do
        create(
          :transfer,
          from: counterparty,
          account: account,
          to: account,
          creator: user,
          status: 'hold',
          amount_in_cents: 10_000,
          completion_estimate: 5.days.from_now,
          context: PaySomeone::Query::CONTEXT
        ).reload
      end

      let!(:other_xfer) do
        create(
          :transfer,
          from: counterparty,
          account: other_account,
          to: other_account,
          creator: user,
          process_on: 1.day.from_now,
          amount_in_cents: 20_000,
          status: 'hold',
          context: PaySomeone::Query::CONTEXT
        ).reload
      end

      let!(:zpay_xfer) do
        create(
          :transfer,
          from: account,
          account: account,
          to: individual_account,
          creator: user,
          process_on: Date.current,
          amount_in_cents: 20_00,
          status: 'hold',
          context: PaySomeone::Query::ZETA_PAY_CONTEXT
        ).reload
      end

      let!(:old_xfer) do
        create(
          :transfer,
          from: counterparty,
          account: account,
          to: account,
          creator: user,
          amount_in_cents: 10_000,
          process_on: 2.weeks.ago,
          processed_at: 2.weeks.ago,
          status: 'sent',
          effective_date: 2.weeks.ago,
          transaction_appeared_at: 5.days.ago,
          context: PaySomeone::Query::CONTEXT
        ).reload
      end

      context 'upcoming' do
        it 'returns the upcoming results of the pay someone query' do
          expect(subject.results).to match_array [xfer]
        end

        context 'with zeta pay' do
          subject do
            described_class.new(
              user: user,
              filter: 'upcoming',
              account: account,
              include_zeta_pay: true
            )
          end

          it 'returns the upcoming results of the pay someone query' do
            expect(subject.results).to match_array [xfer, zpay_xfer]
          end
        end
      end

      context 'historical' do
        let(:filter) { 'history' }

        it 'returns the historical results of the pay someone query' do
          expect(subject.results).to match_array [old_xfer]
        end
      end

      context 'filtered by account' do
        subject do
          described_class.new(user: user, filter: 'upcoming', account: account)
        end

        it 'returns the upcoming results for the specified account' do
          expect(subject.results).to match_array [xfer]
        end
      end
    end
  end
end
