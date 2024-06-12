# == Schema Information
#
# Table name: ledger_items
#
#  id                      :bigint           not null, primary key
#  credit_amount_in_cents  :integer          default(0), not null
#  debit_amount_in_cents   :integer          default(0), not null
#  ending_balance_in_cents :integer          not null
#  notes                   :string
#  originated_from         :string
#  source_type             :string           not null
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  source_id               :integer          not null
#  subaccount_id           :integer          not null
#
# Indexes
#
#  index_ledger_items_on_source_id_and_source_type  (source_id,source_type)
#  index_ledger_items_on_subaccount_id              (subaccount_id)
#

require 'rails_helper'

RSpec.describe LedgerItem, type: :model do
  let(:account) { create :account }
  let!(:goal) { create :goal, account: account }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:ledger_item) { create :ledger_item, goal: goal }

  describe '#instrument_save' do
    it 'is called on save' do
      expect(ledger_item).to receive(:instrument_save)
      ledger_item.update!(credit_amount_in_cents: 1000)
    end

    describe 'balance information changes' do
      context 'on update' do
        it 'instruments an event for each subaccount owner' do
          notifier = Sockets::Deliverer.new(obj: goal, event: 'goal.update')
          expect(notifier).to receive(:process)
          expect(Sockets::Deliverer).to receive(:new)
            .with(obj: goal, event: 'goal.update')
            .and_return(notifier)
          ledger_item.update!(debit_amount_in_cents: 8_675_309)
        end
      end

      context 'on create' do
        let(:ledger_item) { build :ledger_item, goal: goal }

        it 'instruments an event for each subaccount owner' do
          notifier = Sockets::Deliverer.new(obj: goal, event: 'goal.update')
          expect(notifier).to receive(:process)
          expect(Sockets::Deliverer).to receive(:new)
            .with(obj: goal, event: 'goal.update')
            .and_return(notifier)
          ledger_item.save!
        end
      end
    end
  end
end
