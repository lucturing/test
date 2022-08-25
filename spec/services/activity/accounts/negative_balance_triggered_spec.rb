require 'rails_helper'

RSpec.describe Activity::Accounts::NegativeBalanceTriggered do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: Activity::Accounts::NegativeBalanceTriggered,
      meta: {
        id: account.id,
        available_balance: -120,
        current_balance: -120
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::NegativeBalanceTriggered::EVENT
      ).to eq 'negative_balance_triggered'
    end
  end

  describe '#process' do
    before do
      allow(event).to receive(:process).and_return true
      event.save
    end

    context 'user has no goals' do
      it 'runs successfully' do
        expect { subject.process }.to_not raise_error
      end
    end

    context 'user has goals' do
      let(:goal) do
        create(
          :goal,
          account: account,
          creator: user,
          user_ids: account.user_ids
        )
      end
      let!(:ledger_1) do
        goal.ledger_items.create(
          credit_amount_in_cents: 50_000,
          source: create(:tran, account: account),
          ending_balance_in_cents: 50_000
        )
      end
      let(:goal2) do
        create(
          :goal,
          account: account,
          creator: user,
          user_ids: account.user_ids
        )
      end
      let!(:ledger_2) do
        goal2.ledger_items.create(
          credit_amount_in_cents: 50_000,
          source: create(:tran, account: account),
          ending_balance_in_cents: 50_000
        )
      end

      it 'zeros out the goal balances' do
        expect(goal.balance_in_cents).to_not eq 0
        expect(goal2.balance_in_cents).to_not eq 0
        subject.process
        expect(goal.reload.balance_in_cents).to eq 0
        expect(goal2.reload.balance_in_cents).to eq 0
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
