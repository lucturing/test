require 'rails_helper'

RSpec.describe Categories::Destroyer do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:custom) { create(:category, team: account.team, custom: true) }
  let!(:matching_trans) { create(:tran, category: custom, account: account) }
  let!(:category) { account.team.default_category }
  let!(:not_matching_trans) do
    create(:tran, category: category, account: account)
  end

  let(:subject) { described_class.new(category: custom) }

  describe '#new' do
    it 'expects a category' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#account_ids' do
    it 'returns the expected ids' do
      expect(subject.account_ids).to eq [account.id]
    end
  end

  describe '#trans_to_reset' do
    it 'returns the expected transactions' do
      expect(subject.trans_to_reset).to eq [matching_trans]
    end
  end

  describe '#process' do
    it 'updates the expected transactions to the default category' do
      expect(matching_trans.category).to eq custom
      expect(not_matching_trans.category).to eq category
      subject.process
      expect(matching_trans.reload.category).to eq Category
           .for_user(user)
           .find_by(name: Team::DEFAULT_CATEGORY)
      expect(not_matching_trans.reload.category).to eq category
    end

    it 'deletes the category object' do
      expect { subject.process }.to change(
        Category.for_user(user).custom,
        :count
      ).by(-1)
      expect(Category.find_by(id: custom.id)).to eq nil
    end
  end
end
