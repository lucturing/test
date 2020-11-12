require 'rails_helper'

RSpec.describe Categories::Destroyer do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:rel) do
    Relationship.create_couple(user: user, partner: account.users.last)
  end
  let(:custom) { create(:category, relationship: rel, custom: true) }
  let!(:matching_trans) do
    create(:tran, category: custom.name, account: account)
  end
  let!(:not_matching_trans) do
    create(:tran, category: Tran::DEFAULT_CATEGORY, account: account)
  end
  let!(:not_owned_matching_trans) do
    create(:tran, category: custom.name, account: create(:account))
  end

  let(:subject) { described_class.new(category: custom) }

  describe '#new' do
    it 'expects a category' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#primary_relationship_user_account_ids' do
    it 'returns the expected ids' do
      expect(subject.primary_relationship_user_account_ids).to eq [account.id]
    end
  end

  describe '#trans_to_reset' do
    it 'returns the expected transactions' do
      expect(subject.trans_to_reset).to eq [matching_trans]
    end
  end

  describe '#process' do
    it 'updates the expected transactions to the default category' do
      expect(matching_trans.category).to eq custom.name
      expect(not_matching_trans.category).to eq Tran::DEFAULT_CATEGORY
      expect(not_owned_matching_trans.category).to eq custom.name
      subject.process
      expect(matching_trans.reload.category).to eq Tran::DEFAULT_CATEGORY
      expect(not_matching_trans.reload.category).to eq Tran::DEFAULT_CATEGORY
      expect(not_owned_matching_trans.reload.category).to eq custom.name
    end

    it 'deletes the category object' do
      expect { subject.process }.to change(user.categories.custom, :count).by(
        -1
      )
      expect(Category.find_by(id: custom.id)).to eq nil
    end
  end
end
