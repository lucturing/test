require 'rails_helper'

RSpec.describe Bills::Editor do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let(:cp) { create :counterparty, :ach, creator: user }
  let(:day_of_month) { Date.current.day }
  let(:bill) do
    create(
      :bill,
      account: account,
      creator: user,
      starts_on: Date.current,
      day_one: day_of_month,
      amount_in_cents: 100_00,
      frequency: 'monthly'
    )
  end

  let(:subject) { described_class.new(bill: bill, data: data, user: user) }

  describe '#process' do
    context 'when updating the amount' do
      let(:data) { { amount_in_cents: 123_45 } }

      it 'updates the amount and reissues the payments' do
        expect { subject.process }.to(
          change do
              [
                bill.amount_in_cents,
                bill.bill_payments.reload.not_canceled.first.amount_in_cents
              ]
            end
            .from([100_00, 100_00])
            .to([123_45, 123_45])
        )
      end
    end

    context 'when updating reserve mode' do
      it 'sets the from object to the bills account when smart' do
        expect do
          described_class.new(
            bill: bill,
            data: {
              reserve_mode: 'smart'
            },
            user: user
          ).process
        end.to(change { bill.reload.from }.to(account))
      end

      it 'sets the from object to the bills subaccount when manual/flex' do
        expect do
          described_class.new(
            bill: bill,
            data: {
              reserve_mode: 'manual'
            },
            user: user
          ).process
        end.to(change { bill.reload.from }.to(a_kind_of(BillReserve)))
      end
    end

    context 'when updating the day one of a monthly bill' do
      let(:today) { Date.parse('2023-02-01') }
      let(:data) { { day_one: 31 } }

      before { Timecop.freeze(today) }
      after { Timecop.return }

      it 'updates the day, cancels existing payment, and issues a new one' do
        expect { subject.process }.to(
          change do
              [
                bill.reload.day_one,
                bill.bill_payments.not_canceled.first.due_date.day,
                bill.bill_payments.first.canceled_at
              ]
            end
            .from([day_of_month, day_of_month, nil])
            .to([31, 28, a_kind_of(Time)])
        )
      end

      context 'day is invalid' do
        let(:data) { { day_one: 32 } }

        it 'raises an error' do
          expect { subject.process }.to_not(change { bill.reload.day_one })
          expect(subject.errors).to eq(
            [{ error: 'must be between 1 and 31', field: 'day_one' }]
          )
        end
      end
    end

    context 'setting up autopay', :include_vault_client do
      let(:data) do
        {
          autopay: true,
          counterparty_id: cp.id,
          from_id: account.id,
          from_type: 'Account'
        }
      end

      it 'sets the bill to autopay' do
        expect { subject.process }.to(
          change { [bill.reload.counterparty_id, bill.reload.autopay] }
            .from([nil, false])
            .to([cp.id, true])
        )
      end

      it 'cancels existing payments and reissues' do
        expect { subject.process }.to(
          change { bill.reload.bill_payments.not_canceled.first.payable? }
            .from(false)
            .to(true)
        )
      end
    end
  end
end
