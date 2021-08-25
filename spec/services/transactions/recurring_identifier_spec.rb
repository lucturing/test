require 'rails_helper'

RSpec.describe Transactions::RecurringIdentifier do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }

  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let!(:category) { rel.categories.find_by(name: 'utilities') }

  let!(:tx1) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: Time.now.utc.beginning_of_month + 1.day
    )
  end

  let!(:tx2) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: Time.now.utc.beginning_of_month + 1.day
    )
  end

  let!(:tx3) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'pickles',
      display_date: Time.now.utc.beginning_of_month + 1.day
    )
  end

  let!(:tx4) do
    create(
      :posted_tran,
      account: account,
      category_id: category.id,
      name: 'baconcandy',
      display_date: Time.now.utc.beginning_of_month + 1.day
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

  describe '#run' do
    it 'returns the possible bills' do
      expect(subject).to receive(:possible_bills).and_return [tx1, tx2, tx3]
      subject.run
    end
  end
end
