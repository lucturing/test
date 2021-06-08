require 'rails_helper'

RSpec.describe Goals::Creator do
  let!(:user) { create :user, :with_account }
  let(:account) { user.accounts.first }
  let!(:counterparty) { create(:counterparty, creator: user) }
  let(:data) do
    {
      nickname: 'My goal',
      emoji: '🥦',
      purpose: 'custom',
      target_amount_in_cents: 120_000,
      target_date: 1.year.from_now.to_date,
      autosave: true,
      auto_amount_in_cents: 10_000,
      auto_frequency: 'semi_yearly',
      auto_start_date: 1.week.from_now.to_date,
      auto_day_one: 1,
      auto_month_one: 1,
      auto_day_two: 1,
      auto_month_two: 6,
      auto_from_id: counterparty.id,
      auto_from_type: counterparty.class.to_s
    }
  end

  before do
    AccessibleCounterparty.create(
      user: user, counterparty: counterparty, added_by_id: user.id
    )
  end

  describe '#new' do
    it 'expects two arguments' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to raise_error ArgumentError
      expect { described_class.new(user: user, data: {}) }.to_not raise_error
    end

    it 'instantiates a new goal with expected attributes' do
      creator = described_class.new(user: user, data: data)
      g = creator.goal
      expect(g.nickname).to eq data[:nickname]
      expect(g.emoji).to eq data[:emoji]
      expect(g.purpose).to eq data[:purpose]
      expect(g.target_amount_in_cents).to eq data[:target_amount_in_cents]
      expect(g.target_date).to eq data[:target_date]
      expect(g.creator_id).to eq user.id
      expect(g.user_ids).to eq [user.id]
    end

    it 'safely handles string dates' do
      orig_target = data[:target_date]
      data[:target_date] = orig_target.strftime('%Y-%m-%d')
      creator = described_class.new(user: user, data: data)
      expect(creator.goal.target_date).to eq orig_target
    end
  end

  describe '#create' do
    let(:creator) { described_class.new(user: user, data: data) }

    it 'appends model errors to the errors attr if present' do
      data[:purpose] = nil
      creator.create
      expect(creator.goal.persisted?).to eq false
      expect(creator.errors).to match_array [
                    { field: 'purpose', error: "can't be blank" }
                  ]
    end

    it 'doesnt setup autosave if autosave is off' do
      data[:autosave] = false
      expect(creator).to_not receive(:setup_autosave)
      creator.create
    end

    it 'sets up autosave if on' do
      expect(creator).to receive(:setup_autosave)
      creator.create
    end
  end

  describe '#setup_autosave' do
    let(:creator) { described_class.new(user: user, data: data) }

    before do
      allow_any_instance_of(Account).to receive(:issue_cards).and_return true
    end

    it 'calls to the creator to create the transfer' do
      data[:autosave] = false
      creator.create
      expect(RecurringTransfers::Creator).to receive(:new).with(
        data: {
          to_id: creator.goal.id,
          to_type: 'Subaccount',
          from_id: counterparty.id,
          from_type: 'Counterparty',
          amount_in_cents: data[:auto_amount_in_cents],
          frequency: data[:auto_frequency],
          day_one: data[:auto_day_one],
          day_two: data[:auto_day_two],
          month_one: data[:auto_month_one],
          month_two: data[:auto_month_two]
        },
        user: user,
        no_notify: true
      ).and_call_original
      expect_any_instance_of(RecurringTransfers::Creator).to receive(:create)
      creator.setup_autosave
    end

    it 'doesnt create additional transfers if it already has one (idempotent)' do
      creator.create
      expect(creator.goal.incoming_recurring_transfers.count).to eq 1
      expect { creator.setup_autosave }.to change(RecurringTransfer, :count).by(
        0
      )
    end
  end
end
