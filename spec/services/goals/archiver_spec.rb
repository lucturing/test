require 'rails_helper'

RSpec.describe Goals::Archiver do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:counterparty) { create(:counterparty, creator: user) }
  let(:goal) { create(:goal, account: account, creator: user) }

  let(:subject) { described_class.new(goal: goal, user: user) }

  describe '#new' do
    it 'expects a goal and a user' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(goal: goal) }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    it 'raises an exception if the current user isnt authorized to archive this goal' do
      expect {
        described_class.new(goal: goal, user: build(:user)).process
      }.to raise_error UnauthorizedError
    end

    it 'updates the archival info on the goal' do
      expect(goal.archiver).to eq nil
      expect(goal.archived_at).to eq nil
      subject.process
      expect(goal.archiver).to eq user
      expect(goal.archived_at).to_not eq nil
    end

    context 'for a goal with scheduled transfers' do
      it 'cancels any unprocessed transfers from the goal' do
        xfer =
          create(
            :transfer,
            from: goal,
            to: account,
            amount_in_cents: 100,
            creator: user
          )
        expect(xfer.canceled_at).to eq nil
        subject.process
        expect(xfer.reload.canceled_at).to_not eq nil
      end

      it 'cancels any unprocess transfers to the goal' do
        xfer =
          create(
            :transfer,
            to: goal,
            from: counterparty,
            amount_in_cents: 100,
            creator: user
          )
        expect(xfer.canceled_at).to eq nil
        subject.process
        expect(xfer.reload.canceled_at).to_not eq nil
      end
    end

    context 'for a goal with recurring transfers' do
      it 'cancels any recurring transfers from the goal' do
        xfer =
          create(
            :recurring_transfer,
            frequency: 'monthly',
            day_one: 1,
            from: goal,
            to: account,
            amount_in_cents: 100,
            creator: user
          )
        expect(xfer.deleted_at).to eq nil
        subject.process
        expect(xfer.reload.deleted_at).to_not eq nil
      end

      it 'cancels any recurring transfers to the goal' do
        xfer =
          create(
            :recurring_transfer,
            frequency: 'monthly',
            day_one: 1,
            to: goal,
            from: account,
            amount_in_cents: 100,
            creator: user
          )
        expect(xfer.deleted_at).to eq nil
        subject.process
        expect(xfer.reload.deleted_at).to_not eq nil
      end
    end

    context 'for a goal with a balance' do
      before do
        LedgerItem.create!(
          goal: goal,
          credit_amount_in_cents: 10_000,
          ending_balance_in_cents: 10_000,
          source: create(:tran, account: account)
        )
      end

      it 'transfers the balance to the main account' do
        expect(goal.balance_in_cents).to eq 10_000
        expect(user.goals.find_by(purpose: 'general')).to be_nil
        subject.process

        expect(subject.xfer).to be_present
        expect(subject.xfer.to).to eq account
        expect(subject.xfer.from).to eq goal
        expect(subject.xfer.amount_in_cents).to eq 10_000
        expect(goal.balance_in_cents).to eq 0
      end
    end
  end
end
