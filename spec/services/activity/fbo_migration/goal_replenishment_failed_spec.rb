require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::FboMigration::GoalReplenishmentFailed do
  let(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let(:event) do
    ActivityEvent.new(user: user, meta: the_meta, event: described_class::EVENT)
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    let(:the_meta) { { account_id: account.id } }

    it_behaves_like 'an activity that creates an alert' do
      let!(:team) { create :team, members: [user], accounts: [account] }
      let(:title) do
        '⚠️  Your goal balances were not moved to your new account.'
      end
      let(:body) do
        "There weren't enough funds in your new account to move your goal balances. Make another deposit to top up your goals!"
      end
      let(:meta) { event.meta.merge(grouping: 'overview') }
    end

    context 'with 1 goal' do
      let(:the_meta) { { account_id: account.id, unreplenished: ['Cat Food'] } }

      it_behaves_like 'an activity that creates an alert' do
        let!(:team) { create :team, members: [user], accounts: [account] }
        let(:title) do
          '⚠️  Your goal balances were not moved to your new account.'
        end
        let(:body) do
          "There weren't enough funds in your new account to move your Cat Food goal balances. Make another deposit to top up your goals!"
        end
        let(:meta) { event.meta.merge(grouping: 'overview') }
      end
    end

    context 'with 2 goals' do
      let(:the_meta) do
        { account_id: account.id, unreplenished: ['Cat Food', 'Bat Food'] }
      end

      it_behaves_like 'an activity that creates an alert' do
        let!(:team) { create :team, members: [user], accounts: [account] }
        let(:title) do
          '⚠️  Your goal balances were not moved to your new account.'
        end
        let(:body) do
          "There weren't enough funds in your new account to move your Cat Food and Bat Food goal balances. Make another deposit to top up your goals!"
        end
        let(:meta) { event.meta.merge(grouping: 'overview') }
      end
    end

    context 'with 4 goals' do
      let(:the_meta) do
        {
          account_id: account.id,
          unreplenished: ['Cat Food', 'Bat Food', 'Rat Food', 'Gnat Food']
        }
      end

      it_behaves_like 'an activity that creates an alert' do
        let!(:team) { create :team, members: [user], accounts: [account] }
        let(:title) do
          '⚠️  Your goal balances were not moved to your new account.'
        end
        let(:body) do
          "There weren't enough funds in your new account to move your Cat Food, Bat Food, Rat Food, and 1 more goal balances. Make another deposit to top up your goals!"
        end
        let(:meta) { event.meta.merge(grouping: 'overview') }
      end
    end

    context 'with 23 goals' do
      let(:the_meta) do
        {
          account_id: account.id,
          unreplenished: 23.times.map { Faker::CryptoCoin.coin_name }
        }
      end

      it_behaves_like 'an activity that creates an alert' do
        let!(:team) { create :team, members: [user], accounts: [account] }
        let(:title) do
          '⚠️  Your goal balances were not moved to your new account.'
        end
        let(:body) do
          "There weren't enough funds in your new account to move your #{the_meta[:unreplenished].first(3).join(', ')}, and 20 more goal balances. Make another deposit to top up your goals!"
        end
        let(:meta) { event.meta.merge(grouping: 'overview') }
      end
    end
  end
end
