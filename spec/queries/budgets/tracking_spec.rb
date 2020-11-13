require 'rails_helper'

RSpec.describe Budgets::Tracking do
  let(:account) { create(:account) }
  let!(:rel) do
    Relationship.create_couple(
      user: account.users.first, partner: account.users.last
    )
  end
  let(:user) { account.users.first }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let(:range_start) { 1.month.ago.iso8601 }
  let(:range_end) { Time.now.utc.iso8601 }

  subject do
    described_class.new(
      user: user,
      range_start: range_start,
      range_end: range_end,
      grouping: 'spend'
    )
  end

  describe '#data' do
    it 'returns the expected object' do
      obj = subject.data
      expect(obj.id).to eq "#{user.id}-spend-#{
           DateTime.parse(range_start).to_i
         }-#{DateTime.parse(range_end).to_i}"
      expect(obj.grouping).to eq 'spend'
      expect(obj.range_start).to eq DateTime.parse(range_start).iso8601
      expect(obj.range_end).to eq DateTime.parse(range_end).iso8601
      expect(obj.budget_amount_in_cents).to eq 0
      expect(obj.budget_set_by_user).to eq false
      expect(obj.amount_in_cents).to eq pending.amount_in_cents +
           posted.amount_in_cents
      expect(obj.segments.present?).to eq true
    end
  end
end
