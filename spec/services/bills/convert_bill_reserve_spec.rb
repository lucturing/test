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
    context 'Bill is in manual reserve mode' do
      let(:reserve_mode) { 'manual' }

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
        it 'does not create or modify any bill reserve subaccount' do
          expect { subject.process }.to_not(
            change { BillReserve.all.reload.map(&:attributes) }
          )
        end
      end
    end

    context 'Bill is in smart reserve mode' do
      let(:reserve_mode) { 'smart' }

      context 'bill does not have a bill reserve subaccount associated' do
        it 'does not create or modify any bill reserve subaccount' do
          expect { subject.process }.to_not(
            change { BillReserve.count }.from(0)
          )
        end
      end

      context 'bill has an archived bill reserve subaccount' do
        let!(:existing) do
          create :bill_reserve, bill: bill, archived_at: Time.current
        end

        it 'does not create or modify any bill reserve subaccount' do
          expect { subject.process }.to_not(
            change { BillReserve.all.reload.map(&:attributes) }
          )
        end
      end

      context 'bill has an active bill reserve subaccount' do
        let!(:existing) do
          create(
            :bill_reserve,
            account: account,
            bill: bill,
            balance_in_cents: 200_00
          ).tap do |br|
            create(
              :ledger_item,
              credit_amount_in_cents: 200_00,
              ending_balance_in_cents: 200_00,
              subaccount: br,
              source: create(:tran)
            )
          end
        end

        it 'archives the existing bill reserve subaccount' do
          expect { subject.process }.to(
            change { bill.bill_reserve.reload.archived? }.from(false).to(true)
          )
        end

        it 'moves $ back into ATS if necessary' do
          expect { subject.process }.to(
            change do
              Transfer.where(
                to: account,
                from: bill.bill_reserve,
                amount_in_cents: 200_00
              ).count
            end.by(1)
          )
        end
      end
    end
  end
end
