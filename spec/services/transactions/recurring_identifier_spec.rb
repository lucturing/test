require 'rails_helper'

RSpec.describe Transactions::RecurringIdentifier do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let!(:category) do
    account.team.categories.find_or_create_by(name: 'utilities')
  end

  let!(:tx1) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: 1.month.ago
    )
  end

  let!(:tx2) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: 1.month.ago
    )
  end

  let!(:tx3) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: 1.month.ago
    )
  end

  let!(:tx4) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'baconcandy',
      display_date: 1.month.ago
    )
  end

  let(:subject) { described_class.new(user: user, account: account) }

  describe '#new' do
    it 'requires an account and user arg' do
      expect { described_class.new }.to raise_error ArgumentError
      expect {
        described_class.new(account: account)
      }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#possible_bills' do
    it 'returns the possible bills' do
      expect(subject.possible_bills.map(&:name)).to eq ['pickles']
    end
  end
end
