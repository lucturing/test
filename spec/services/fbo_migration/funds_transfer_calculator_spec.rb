require 'rails_helper'

RSpec.describe FboMigration::FundsTransferCalculator do
  # let!(:user) { create :user, :with_account, :with_partner }
  # let(:account) { user.main_account }
  # let(:counterparty) { create(:counterparty, creator: user, account: account) }
  # subject { described_class.for(account) }
  # describe '#outstanding_paysomeone_checks' do
  #   let!(:paysomeone_cashed) do
  #     create :bill_payment,
  #            context: PaySomeone::Query::BILL_CONTEXT,
  #            account: account,
  #            creator: user,
  #            from: account,
  #            tp_status: :sent,
  #            send_date: 1.week.ago,
  #            transaction_appeared_at: Date.current,
  #            bill_counterparty:
  #              create(:bill_counterparty, account: account, creator: user)
  #   end
  #   let!(:paysomeone_uncashed) do
  #     create :bill_payment,
  #            context: PaySomeone::Query::BILL_CONTEXT,
  #            account: account,
  #            creator: user,
  #            from: account,
  #            tp_status: :sent,
  #            send_date: Date.current,
  #            transaction_appeared_at: nil,
  #            bill_counterparty:
  #              create(:bill_counterparty, account: account, creator: user)
  #   end
  #   let!(:paysomeone_scheduled) do
  #     create :bill_payment,
  #            context: PaySomeone::Query::BILL_CONTEXT,
  #            account: account,
  #            creator: user,
  #            from: account,
  #            tp_status: :sent,
  #            send_date: 1.week.from_now,
  #            transaction_appeared_at: nil,
  #            bill_counterparty:
  #              create(:bill_counterparty, account: account, creator: user)
  #   end
  #   let!(:partner_paysomeone_uncashed) do
  #     create :bill_payment,
  #            context: PaySomeone::Query::BILL_CONTEXT,
  #            account: account,
  #            creator: user,
  #            from: account,
  #            tp_status: :sent,
  #            send_date: 1.week.ago,
  #            transaction_appeared_at: nil,
  #            bill_counterparty:
  #              create(:bill_counterparty, account: account, creator: user)
  #   end
  #   let!(:other_uncashed) do
  #     create :bill_payment,
  #            context: :billpay,
  #            account: account,
  #            creator: user,
  #            from: account,
  #            tp_status: :sent,
  #            send_date: 1.week.ago,
  #            transaction_appeared_at: nil,
  #            bill_counterparty:
  #              create(:bill_counterparty, account: account, creator: user)
  #   end
  #   it 'returns tx-free pending, scheduled, & sent "paysomeone" bill payments on this account' do
  #     expect(subject.outstanding_paysomeone_checks).to contain_exactly(
  #       paysomeone_uncashed,
  #       partner_paysomeone_uncashed,
  #       paysomeone_scheduled
  #     )
  #   end
  # end
  # describe '#outstanding_transfers' do
  #   let!(:upcoming_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: Date.current,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:upcoming_partner_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user.onboarding_partner,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: 2.days.from_now,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:incomplete_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user.onboarding_partner,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :sent,
  #            process_on: 1.day.ago,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:completed_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :sent,
  #            process_on: 1.day.ago,
  #            transaction_appeared_at: 2.days.ago
  #   end
  #   let!(:other_transfer) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :transfer,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: Date.current,
  #            transaction_appeared_at: nil
  #   end
  #   it 'only includes complete non-paysomeone transfers on this account' do
  #     expect(subject.outstanding_transfers).to contain_exactly(other_transfer)
  #   end
  # end
  # describe '#outstanding_paysomeone_ach' do
  #   let!(:upcoming_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: Date.current,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:upcoming_partner_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user.onboarding_partner,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: Date.current,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:incomplete_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user.onboarding_partner,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :sent,
  #            process_on: 2.days.ago,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:completed_paysomeone) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :paysomeone,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :sent,
  #            process_on: 1.week.ago,
  #            transaction_appeared_at: 2.days.ago
  #   end
  #   let!(:other_transfer) do
  #     create :transfer,
  #            amount_in_cents: 100_000,
  #            creator: user,
  #            context: :transfer,
  #            to: counterparty,
  #            account: account,
  #            from: account,
  #            status: :pending,
  #            process_on: 2.days.ago,
  #            transaction_appeared_at: nil
  #   end
  #   it 'only includes complete paysomeone transfers on this account' do
  #     expect(subject.outstanding_paysomeone_ach).to contain_exactly(
  #       upcoming_paysomeone,
  #       upcoming_partner_paysomeone,
  #       incomplete_paysomeone
  #     )
  #   end
  # end
  # describe '#bank_hold_total' do
  #   let!(:on_hold) do
  #     create :transfer,
  #            amount_in_cents: 200,
  #            creator: user,
  #            to: account,
  #            account: account,
  #            from: counterparty,
  #            status: :pending,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:unheld) do
  #     create :transfer,
  #            amount_in_cents: 10_000,
  #            creator: user,
  #            to: account,
  #            account: account,
  #            from: counterparty,
  #            status: :pending,
  #            transaction_appeared_at: nil
  #   end
  #   let!(:on_hold_to_goal) do
  #     create :transfer,
  #            amount_in_cents: 200,
  #            creator: user,
  #            to: create(:goal, creator: user, account: account),
  #            account: account,
  #            from: counterparty,
  #            status: :pending,
  #            transaction_appeared_at: nil
  #   end
  #   before do
  #     [on_hold, on_hold_to_goal].map do |xfer|
  #       xfer.update!(completion_estimate: 1.day.from_now)
  #     end
  #     unheld.update!(completion_estimate: 1.day.ago)
  #   end
  #   it 'includes all transfers on hold from an external source' do
  #     expect(subject.bank_hold_total).to eq 400
  #   end
  # end
  # describe '#total_to_transfer' do
  #   before { account.update!(last_available_balance: 100_000) }
  #   context 'no pending paysomeone ACH or checks' do
  #     it 'returns available balance' do
  #       expect(subject.total_to_transfer).to eq 100_000
  #     end
  #   end
  #   context 'pending transfers or checks add up to less than total balance' do
  #     let!(:paysomeone_uncashed) do
  #       create :bill_payment,
  #              amount_in_cents: 20_000,
  #              context: PaySomeone::Query::BILL_CONTEXT,
  #              account: account,
  #              creator: user,
  #              from: account,
  #              tp_status: :sent,
  #              send_date: 1.week.ago,
  #              transaction_appeared_at: nil,
  #              bill_counterparty:
  #                create(:bill_counterparty, account: account, creator: user)
  #     end
  #     let!(:incomplete_paysomeone) do
  #       create :transfer,
  #              amount_in_cents: 10_000,
  #              creator: user.onboarding_partner,
  #              context: :paysomeone,
  #              to: counterparty,
  #              account: account,
  #              from: account,
  #              process_on: 1.day.from_now,
  #              status: :sent,
  #              transaction_appeared_at: nil
  #     end
  #     let!(:incomplete_transfer) do
  #       create :transfer,
  #              amount_in_cents: 40_000,
  #              creator: user.onboarding_partner,
  #              to: counterparty,
  #              account: account,
  #              from: account,
  #              process_on: 2.days.ago,
  #              status: :sent,
  #              transaction_appeared_at: nil
  #     end
  #     it 'returns available balance less pending items' do
  #       expect(subject.total_to_transfer).to eq 30_000
  #     end
  #   end
  #   context 'pending paysomeone ACH or checks add up to more than total balance' do
  #     let!(:paysomeone_uncashed) do
  #       create :bill_payment,
  #              amount_in_cents: 200_000,
  #              context: :paysomeone,
  #              account: account,
  #              creator: user,
  #              from: account,
  #              send_date: 1.week.ago,
  #              tp_status: :sent,
  #              transaction_appeared_at: nil,
  #              bill_counterparty:
  #                create(:bill_counterparty, account: account, creator: user)
  #     end
  #     let!(:incomplete_paysomeone) do
  #       create :transfer,
  #              amount_in_cents: 100_000,
  #              creator: user.onboarding_partner,
  #              context: :paysomeone,
  #              to: counterparty,
  #              account: account,
  #              from: account,
  #              process_on: 2.days.ago,
  #              status: :sent,
  #              transaction_appeared_at: nil
  #     end
  #     it 'returns 0, never negative' do
  #       expect(subject.total_to_transfer).to eq 0
  #     end
  #   end
  # end
end
