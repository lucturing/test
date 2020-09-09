# == Schema Information
#
# Table name: transfers
#
#  id                    :bigint           not null, primary key
#  amount_in_cents       :integer          not null
#  canceled_at           :datetime
#  canceled_by_user      :boolean          default(FALSE)
#  creator_type          :string           not null
#  effective_date        :date
#  from_type             :string           not null
#  process_at            :datetime
#  process_now           :boolean          default(FALSE), not null
#  processed_at          :datetime
#  service               :string           not null
#  status                :string           default("hold"), not null
#  to_type               :string           not null
#  tp_error              :string
#  created_at            :datetime         not null
#  updated_at            :datetime         not null
#  creator_id            :integer          not null
#  from_id               :integer          not null
#  recurring_transfer_id :integer
#  to_id                 :integer          not null
#  tp_id                 :string
#
# Indexes
#
#  index_transfers_on_canceled_at                  (canceled_at)
#  index_transfers_on_creator_id_and_creator_type  (creator_id,creator_type)
#  index_transfers_on_from_id_and_from_type        (from_id,from_type)
#  index_transfers_on_process_at                   (process_at)
#  index_transfers_on_processed_at                 (processed_at)
#  index_transfers_on_recurring_transfer_id        (recurring_transfer_id)
#  index_transfers_on_status                       (status)
#  index_transfers_on_to_id_and_to_type            (to_id,to_type)
#  index_transfers_on_tp_id                        (tp_id)
#

require 'rails_helper'

RSpec.describe Transfer, type: :model do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:goal) { create(:goal, user_ids: account.user_ids, creator: user) }

  let(:recurring) do
    create(
      :recurring_transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      frequency: 'monthly',
      day_one: 1
    )
  end

  let(:subject) do
    create(
      :transfer,
      from: goal,
      to: account,
      creator: user,
      amount_in_cents: 10_000,
      process_at: Time.now.utc,
      service: Transfer::DEFAULT_SERVICE
    )
  end

  describe '.unprocessed' do
  end

  describe '.enqueue_ready_transfers' do
  end

  describe '#direction' do
    it 'returns debit if the to object is a counterparty' do
      subject.from = account
      subject.to = build(:counterparty)
      expect(subject.direction).to eq 'debit'
    end

    it 'returns credit if the from object is a counterparty' do
      subject.from = build(:counterparty)
      expect(subject.direction).to eq 'credit'
    end

    it 'returns credit if its from the account to the goal' do
      subject.from = account
      subject.to = goal
      expect(subject.direction).to eq 'credit'
    end

    it 'returns debit if its from the goal to the account' do
      subject.from = goal
      subject.to = account
      expect(subject.direction).to eq 'debit'
    end

    it 'returns credit if its from goal to goal' do
      subject.to = build(:goal)
      expect(subject.direction).to eq 'credit'
    end
  end

  describe '#book?' do
    it 'returns true for a goal to goal' do
      subject.to = build(:goal)
      expect(subject.book?).to eq true
    end

    it 'returns true for a goal to an account' do
      expect(subject.book?).to eq true
    end

    it 'returns true for an account to a goal' do
      subject.from = account
      subject.to = goal
      expect(subject.book?).to eq true
    end

    it 'returns false if its counterparty to goal' do
      subject.to = build(:counterparty)
      subject.from = goal
      expect(subject.book?).to eq false
    end

    it 'returns false for goal to counterparty' do
      subject.from = build(:counterparty)
      subject.to = goal
      expect(subject.book?).to eq false
    end

    it 'returns false for counterparty to account' do
      subject.from = build(:counterparty)
      subject.to = account
      expect(subject.book?).to eq false
    end

    it 'returns false for account to counterparty' do
      subject.from = account
      subject.to = build(:counterparty)
      expect(subject.book?).to eq false
    end
  end
end
