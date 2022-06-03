require 'rails_helper'

RSpec.describe Bills::ConvertBillReserve do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:cp) { create :counterparty, :ach, creator: user }
  let!(:bill) do
    create(
      :bill,
      account: account,
      creator: user,
      starts_on: Date.current,
      day_one: 1,
      amount_in_cents: 100_00,
      frequency: 'monthly',
      reserve_mode: reserve_mode
    )
  end

  let(:subject) { described_class.new(bill: bill) }

  describe '#process' do
    context 'Bill is in smart reserve mode' do
      let(:reserve_mode) { 'smart' }

      context 'bill does not have a bill reserve subaccount associated' do
        before { bill.bill_reserve.destroy! }

        it 'creates a new related bill subaccount' do
          expect { subject.process }.to(
            change { bill.reload.bill_reserve }
              .from(nil)
              .to(a_kind_of(BillReserve))
          )
          expect(bill.bill_reserve).to have_attributes(
            creator: user,
            account: account,
            purpose: BillReserve::PURPOSE,
            nickname: bill.name
          )
        end
      end

      context 'bill has an archived bill reserve subaccount' do
        before { bill.bill_reserve.update(archived_at: Time.current) }
        it 'activates the existing bill reserve subaccount' do
          expect { subject.process }.to(
            change { bill.bill_reserve.reload.archived? }.from(true).to(false)
          )
        end
      end

      context 'bill has an active bill reserve subaccount' do
        it 'does not create or modify any bill reserve subaccount'
      end
    end

    context 'Bill is in manual reserve mode' do
      context 'bill does not have a bill reserve subaccount associated' do
        it 'does not create or modify any bill reserve subaccount'
      end

      context 'bill has an archived bill reserve subaccount' do
        it 'does not create or modify any bill reserve subaccount'
      end

      context 'bill has an active bill reserve subaccount' do
        it 'archives the existing bill reserve subaccount'
      end
    end
  end
end
