require 'rails_helper'

RSpec.describe Payment do
  let(:user) { create :user, :with_account }

  describe '#to_h' do
    let(:a_monday) { Date.parse('2021-03-01') }
    subject { described_class.new(payment: payment) }

    context 'with an ACH' do
      let!(:payment) do
        create :transfer,
               amount_in_cents: 55_000,
               account: user.main_account,
               process_on: a_monday,
               service: 'standard',
               notes: 'hemlo',
               to: create(:counterparty, name: 'Mom', creator: user),
               from: user.main_account,
               creator: user,
               context: PaySomeone::Query::CONTEXT
      end

      it 'serializes as expected' do
        Timecop.freeze(a_monday) do
          expect(subject.to_h).to eq(
            amount_in_cents: 55_000,
            to_name: 'Mom',
            from_name: 'Available to Spend',
            type: 'ACH',
            memo: 'hemlo',
            send_date: a_monday,
            frequency: 'onetime',
            est_arrival_date: {
              from: a_monday + 2.days,
              to: a_monday + 3.days
            }
          )
        end
      end
    end

    context 'with a check_issue' do
      let!(:payment) do
        create :transfer,
               amount_in_cents: 55_000,
               account: user.main_account,
               process_on: a_monday,
               service: 'standard',
               notes: 'hemlo',
               to: create(:counterparty, :check, name: 'Mom', creator: user),
               from: user.main_account,
               creator: user,
               context: PaySomeone::Query::CONTEXT
      end

      it 'serializes as expected' do
        Timecop.freeze(a_monday) do
          expect(subject.to_h).to eq(
            amount_in_cents: 55_000,
            to_name: 'Mom',
            from_name: 'Available to Spend',
            type: 'Check',
            memo: 'hemlo',
            send_date: a_monday,
            frequency: 'onetime',
            est_arrival_date: {
              from: a_monday + 7.days, # 5 banking days + 1 weekend
              to: a_monday + 14.days # 10 banking days + 2 weekends
            }
          )
        end
      end
    end

    context 'with a wire' do
      let!(:payment) do
        create :transfer,
               amount_in_cents: 55_000,
               account: user.main_account,
               process_on: a_monday,
               notes: 'hoii',
               to:
                 create(
                   :counterparty,
                   name: 'Mom',
                   creator: user,
                   payment_method: :wire
                 ),
               from: user.main_account,
               creator: user,
               context: PaySomeone::Query::CONTEXT
      end

      it 'serializes as expected' do
        Timecop.freeze(a_monday) do
          expect(subject.to_h).to eq(
            amount_in_cents: 55_000,
            to_name: 'Mom',
            from_name: 'Available to Spend',
            type: 'Wire',
            memo: 'hoii',
            frequency: 'onetime',
            send_date: a_monday,
            est_arrival_date: {
              from: a_monday,
              to: a_monday + 1.day
            }
          )
        end
      end
    end
  end
end
