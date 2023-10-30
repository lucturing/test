require 'rails_helper'

RSpec.describe Transactions::FilteredQuery do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let!(:pending) { create(:pending_tran, account: account) }
  let!(:posted) { create(:posted_tran, account: account) }
  let!(:archived) do
    create(
      :posted_tran,
      account: account,
      archived_at: 1.hours.ago,
      archived_reason: 'bologna'
    )
  end
  let!(:other_user_account) { create(:account) }
  let!(:other_user) { account.users.first }
  let!(:other_posted) { create(:posted_tran, account: other_user_account) }
  let!(:other_hold_posted) do
    create(:posted_tran, account: other_user_account, tp_type: 'hold')
  end

  describe '#new' do
    it 'expects a user argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { described_class.new(user: user) }.to_not raise_error
    end

    it 'optionally takes from, to, and status args' do
      expect do
        described_class.new(
          user: user,
          from: 1.month.ago,
          to: Time.now.utc,
          status: :pending
        )
      end
    end
  end

  describe '#transactions' do
    context 'status filters' do
      it 'returns the expected results for :all status' do
        expect(
          described_class.new(user: user, status: :all).transactions.pluck(:id)
        ).to match_array [pending.id, posted.id]
      end

      it 'returns the expected results for :posted status' do
        expect(
          described_class
            .new(user: user, status: :posted)
            .transactions
            .pluck(:id)
        ).to match_array [posted.id]
      end

      it 'returns the expected results for :pending status' do
        expect(
          described_class
            .new(user: user, status: :pending)
            .transactions
            .pluck(:id)
        ).to match_array [pending.id]
      end

      it 'returns all transactions including archived' do
        expect(
          described_class
            .new(user: user, status: :all, include_archived: true)
            .transactions
            .pluck(:id)
        ).to match_array [posted.id, pending.id, archived.id]
      end
    end

    context 'card_id filter' do
      let(:card) { create(:card, account: account) }

      it 'returns the expected results' do
        posted.update(card: card)
        expect(
          described_class
            .new(user: user, card_id: card.id)
            .transactions
            .pluck(:id)
        ).to eq [posted.id]
      end
    end

    context 'category ID filter' do
      let!(:category) do
        create(
          :category,
          name: 'snacks',
          hashtag: '#Snacks',
          team: account.team
        )
      end
      it 'returns the expected results' do
        posted.update(category: category)
        expect(
          described_class
            .new(user: user, category_id: category.id)
            .transactions
            .pluck(:id)
        ).to eq [posted.id]
      end
    end

    context 'category search' do
      let(:category) do
        create(
          :category,
          name: 'booyah',
          hashtag: '#Booyah',
          team: account.team
        )
      end
      it 'returns the expected results' do
        posted.update(category: category)
        expect(
          described_class
            .new(user: user, search: '#Booyah')
            .transactions
            .pluck(:id)
        ).to eq [posted.id]
      end
    end

    context 'search' do
      let!(:card) { create(:card, account: account, name: 'Groceries') }
      before { posted.update(card: card) }

      it 'returns the expected results' do
        expect(
          described_class
            .new(user: user, search: 'groceries')
            .transactions
            .pluck(:id)
        ).to eq [posted.id]
      end
    end

    context 'via_method' do
      let!(:ach_tx) do
        create(:tran, :ach, account: account, amount_in_cents: 100)
      end
      let!(:card_tx) do
        create(:tran, :posted_card, account: account, amount_in_cents: 100)
      end
      let!(:wire_tx) do
        create(
          :tran,
          account: account,
          amount_in_cents: 100,
          transfer: create(:transfer, :wire, from: account)
        )
      end

      describe 'ach' do
        it 'returns the expected results' do
          expect(
            described_class
              .new(user: user, via_method: 'ach')
              .transactions
              .pluck(:id)
          ).to eq [ach_tx.id]
        end
      end
    end
  end
end
