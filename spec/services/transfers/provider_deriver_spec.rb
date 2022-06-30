require 'rails_helper'

RSpec.describe Transfers::ProviderDeriver do
  let(:account) { create(:account, :miser, tp_id: 'account_1') }
  let(:user) { account.users.first }
  let(:account_2) { create(:account, :miser, tp_id: 'account_2') }
  let(:goal) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:goal_2) do
    create(:goal, account: account, user_ids: account.user_ids, creator: user)
  end
  let(:bill_reserve) { create(:bill_reserve, account: account, creator: user) }
  let(:account_2_goal) do
    create(
      :goal,
      account: account_2,
      user_ids: account_2.user_ids,
      creator: account_2.users.first
    )
  end
  let(:account_3) { create(:account, tp_id: 'account_2') }

  let(:cp) { create(:counterparty, :ach, creator: user) }
  let(:wire_cp) { create(:counterparty, :wire, creator: user) }

  let(:xfer) do
    build(
      :transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_on: Date.current,
      service: Transfer::DEFAULT_SERVICE,
      account: account
    )
  end

  let(:subject) { described_class.new(transfer: xfer) }

  describe '.which_for' do
    it 'requires a transfer argument' do
      expect { described_class.which_for }.to raise_error(ArgumentError)
    end

    it 'returns the determination' do
      expect(described_class.which_for(subject)).to eq 'zeta_book'
    end
  end

  describe '#initialize' do
    it 'requires a transfer argument' do
      expect { described_class.new }.to raise_error(ArgumentError)
    end
  end

  describe '#determination' do
    it 'returns ach when an ach counterparty is the from and account as to' do
      xfer.from = cp
      xfer.to = account
      expect(subject.determination).to eq 'ach'
    end

    it 'returns ach when a counterparty is the to and account is from' do
      xfer.to = cp
      xfer.from = account
      expect(subject.determination).to eq 'ach'
    end

    it 'returns unknown when a wire counterparty is the from and account as to' do
      cp.update(payment_method: 'wire')
      xfer.from = cp
      xfer.to = account
      expect(subject.determination).to eq 'unknown'
    end

    it 'returns wire when a wire counterparty is the to and account is from' do
      cp.update(payment_method: 'wire')
      xfer.to = cp
      xfer.from = account
      expect(subject.determination).to eq 'wire'
    end

    it 'returns unknown when a check counterparty is the from and account as to' do
      cp.update(payment_method: 'check')
      xfer.from = cp
      xfer.to = account
      expect(subject.determination).to eq 'unknown'
    end

    it 'returns check when a check counterparty is the to and account is from' do
      cp.update(payment_method: 'check')
      xfer.to = cp
      xfer.from = account
      expect(subject.determination).to eq 'check_issue'
    end

    it 'returns ach when a counterparty is the from and goal as to' do
      xfer.from = cp
      xfer.to = goal
      expect(subject.determination).to eq 'ach'
    end

    it 'returns ach when a counterparty is the to and goal is from' do
      xfer.to = cp
      xfer.from = goal
      expect(subject.determination).to eq 'ach'
    end

    it 'returns zeta_book when an account is the from and goal as to' do
      xfer.from = account
      xfer.to = goal
      expect(subject.determination).to eq 'zeta_book'
    end

    it 'returns zeta_book when an account is the from and bill_reserve as to' do
      xfer.from = account
      xfer.to = bill_reserve
      expect(subject.determination).to eq 'zeta_book'
    end

    it 'returns zeta_book when a account is the to and account is account' do
      xfer.to = account
      xfer.from = goal
      expect(subject.determination).to eq 'zeta_book'
    end

    it 'returns zeta_book when a goal is the from and goal as to' do
      xfer.from = goal
      xfer.to = goal_2
      expect(subject.determination).to eq 'zeta_book'
    end

    it 'returns zeta_book when a bill_reserve is the from and goal as to' do
      xfer.from = bill_reserve
      xfer.to = goal
      expect(subject.determination).to eq 'zeta_book'
    end

    it 'returns book when an account is the from and a different account is the to' do
      xfer.from = account
      xfer.to = account_2
      expect(subject.determination).to eq 'book'
    end

    it 'returns book when a goal is the from and a different account goal is the to' do
      xfer.from = account_2_goal
      xfer.to = account
      expect(subject.determination).to eq 'book'
    end

    it 'returns book when from is a goal on one account and to is a goal on another account' do
      xfer.from = goal
      xfer.to = account_2_goal
      expect(subject.determination).to eq 'book'
    end

    it 'returns book when from is a bill_reserve on one account and to is a goal on another account' do
      xfer.from = bill_reserve
      xfer.to = account_2_goal
      expect(subject.determination).to eq 'book'
    end

    it 'returns wire when from is an account and to is a wire counterparty' do
      xfer.from = account
      xfer.to = wire_cp
      expect(subject.determination).to eq 'wire'
    end

    it 'returns zeta_ach when from is an account and to is an account on a different bank client' do
      xfer.from = account
      xfer.to = account_3
      expect(subject.determination).to eq 'zeta_ach'
    end
  end
end
