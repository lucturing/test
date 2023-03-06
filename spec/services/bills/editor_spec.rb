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
      let(:existing_bp) { bill.bill_payments.first }

      it 'updates the amount and updates (not reissues) existing payments' do
        existing_bp.update(
          due_date: existing_bp.due_date + 1.day,
          amount_in_cents: 101_00,
          status: 'skipped'
        )
        expect { subject.process }.to(
          change do
              [
                bill.amount_in_cents,
                existing_bp.reload.amount_in_cents,
                existing_bp.status,
                bill.bill_payments.count
              ]
            end
            .from([100_00, 101_00, 'skipped', 1])
            .to([123_45, 123_45, 'skipped', 1])
        )
      end

      context 'with errors' do
        before do
          allow_any_instance_of(BillPayment).to receive(:update).and_return(
            false
          )
        end

        it 'populates an error' do
          subject.process
          expect(subject.errors).to eq(
            [
              {
                error: 'Unable to update all upcoming bills with new amount.',
                field: 'amount_in_cents'
              }
            ]
          )
        end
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
      let(:data) { { day_one: 31, starts_on: today } }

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

      context 'starts_on is after existing outstanding payments' do
        let(:account) { create(:account, bill_reserve_window_days: 31) }
        let(:data) { { day_one: 2, starts_on: Date.parse('2023-03-01') } }
        let(:bp) { bill.bill_payments.first }

        it 'does not cancel payments prior to the starts_on date' do
          expect { subject.process }.to_not change { bp.reload.status }
        end

        it 'does not create payments prior to the starts_on date' do
          subject.process
          expect(
            bill.reload.bill_payments.pluck(:status, :due_date)
          ).to contain_exactly(
            ['pending', Date.parse('Wed, 01 Feb 2023')],
            ['canceled', Date.parse('Wed, 01 Mar 2023')],
            ['pending', Date.parse('Thu, 02 Mar 2023')]
          )
        end
      end

      context 'starts_on is before existing outstanding payments' do
        let(:account) { create(:account, bill_reserve_window_days: 31) }
        let(:data) { { day_one: 2, starts_on: Date.parse('2023-02-01') } }
        let(:bp) { bill.bill_payments.first }

        it 'cancels payments prior to the starts_on date' do
          expect { subject.process }.to change { bp.reload.status }.to(
            'canceled'
          )
        end

        it 'create payments on or after the starts_on date' do
          subject.process
          expect(
            bill.reload.bill_payments.pluck(:status, :due_date)
          ).to contain_exactly(
            ['canceled', Date.parse('Wed, 01 Feb 2023')],
            ['pending', Date.parse('Thu, 02 Feb 2023')],
            ['canceled', Date.parse('Wed, 01 Mar 2023')],
            ['pending', Date.parse('Sun, 02 Mar 2023')]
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
