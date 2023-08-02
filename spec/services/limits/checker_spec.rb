require 'rails_helper'

RSpec.describe Limits::Checker do
  let(:account) do
    create(
      :account,
      last_available_balance: account_balance,
      last_balance_updates_at: 1.minute.ago
    )
  end
  let(:card) { create(:card, account: account) }
  let(:user) { account.users.first }
  let(:date) { Date.current.strftime('%m/%d/%Y') }

  let!(:limit_restrictions) do
    %w[day week month].map do |period|
      create(
        :limit_restriction,
        limit_type: limit_type,
        limited_object: account,
        amount_in_cents: 2000,
        period: period
      )
    end
  end

  let(:subject) do
    described_class.new(
      from: from,
      to: to,
      amount_in_cents: amount_in_cents,
      limit_type: limit_type,
      process_now: process_now
    )
  end
  let(:amount_in_cents) { 1000 }
  let(:ats_balance) { 30_00 }
  let(:bill_reserve_balance) { 10_00 }
  let(:account_balance) { ats_balance + bill_reserve_balance }
  let(:process_now) { false }

  before do
    allow_any_instance_of(Accounts::BalancePresenter).to receive(
      :available_checking_balance
    ).and_return(ats_balance)

    allow_any_instance_of(Accounts::BalancePresenter).to receive(:balance)
      .and_return(account_balance)
  end

  describe '#errors' do
    context 'for an ACH debit' do
      let(:limit_type) { 'ach_debit' }
      let(:from) { create(:counterparty, :ach, creator: user) }
      let(:to) { account }

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      it 'returns errors if the amount will exceed limit' do
        create(
          :transfer,
          account: account,
          amount_in_cents: 1500,
          to: to,
          from: from,
          process_on: Date.current
        )
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your incoming transfer limit for #{date}."
            }
          ]
        )
      end

      context 'for a "ghost" account' do
        let(:amount_in_cents) { 12_000_00 }
        let(:subject) do
          described_class.new(
            from: from,
            to: nil,
            amount_in_cents: amount_in_cents,
            limit_type: limit_type,
            process_now: process_now,
            user: user
          )
        end

        it "returns errors if the limit is exceeded for a 'ghost' account" do
          expect(subject.errors).to eq(
            [
              {
                amount_in_cents:
                  "Sorry, this is over your incoming transfer limit for #{date}."
              }
            ]
          )
        end
      end
    end

    context 'for an ACH credit' do
      let(:limit_type) { 'ach_credit' }
      let(:to) { create(:counterparty, :ach, creator: user) }
      let(:from) { account }

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      it 'returns errors if the amount will exceed limit' do
        create(
          :transfer,
          account: account,
          amount_in_cents: 1500,
          to: to,
          from: from,
          process_on: Date.current
        )
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your outgoing transfer limit for #{date}."
            }
          ]
        )
      end
    end

    context 'for an automated ACH credit' do
      let(:limit_type) { LimitRestriction::AUTOMATION_ACH_CREDIT_KEY }
      let(:to) { create(:counterparty, :ach, creator: user) }
      let(:from) { account }
      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end
      context 'when the amount will exceed limit' do
        let(:amount_in_cents) { 10_000 }
        it 'returns errors' do
          expect(subject.errors).to eq(
            [
              {
                amount_in_cents:
                  'Sorry, this is over your paycheck automation transfer limit of $20.00.'
              }
            ]
          )
        end
      end
    end

    context 'for a check deposit' do
      let(:limit_type) { 'mrdc' }

      # checks use the #from as the source
      let(:to) { create(:goal, creator: account.users.first, account: account) }
      let(:from) { to }

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      it 'returns errors if the amount will exceed limit' do
        create(
          :check_deposit,
          account: account,
          amount_in_cents: 100000_00,
          to: to,
          creator: user,
          status: 'sent'
        )
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your check deposit limit for #{date}."
            }
          ]
        )
      end
    end

    context 'for a wire' do
      let(:limit_type) { 'wire' }
      let(:to) { create(:counterparty, :wire, creator: user) }
      let(:from) { account }
      let(:account_balance) { 10_000 }

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      context 'if the amount exceeds the accounts available checking balance and process_on is today' do
        let(:account_balance) { 1_00 }
        let(:ats_balance) { 1_00 }

        it 'returns errors' do
          expect(subject.errors).to eq(
            [
              {
                amount_in_cents:
                  'Available to Spend balance is $1.00, and is not enough to send this wire transfer today.'
              }
            ]
          )
        end
      end

      it 'returns errors if the amount will exceed limit' do
        create(
          :transfer,
          account: account,
          amount_in_cents: 15_00,
          to: to,
          from: from,
          process_on: Date.current
        )
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your wire limit for #{date}."
            }
          ]
        )
      end
    end

    context 'for a check' do
      let(:limit_type) { 'check_issue' }
      let(:to) { create(:counterparty, :check, creator: user) }
      let(:from) { create(:goal, nickname: 'Potato', account: account) }
      let!(:ledger_item) do
        create :ledger_item,
               goal: from,
               ending_balance_in_cents: account_balance
      end

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      context 'for a check from a counterparty' do
        let!(:ledger_item) { nil }
        let(:from) { create(:counterparty, creator: user) }

        it 'returns errors' do
          expect(subject.errors).to eq(
            [{ from_id: 'Checks can only be issued from your Zeta account.' }]
          )
        end
      end

      context 'if the amount exceeds the accounts available checking balance and process_on is today' do
        let(:account_balance) { 100 }
        let!(:ledger_item) do
          create :ledger_item, goal: from, ending_balance_in_cents: 100
        end

        context 'process_now is true' do
          let(:process_now) { true }

          it 'returns errors' do
            expect(subject.errors).to eq(
              [
                {
                  amount_in_cents:
                    'Potato balance is $1.00, and is not enough to send this check today.'
                }
              ]
            )
          end

          context 'bill reserve is included & bill reserve does not cover it' do
            let(:ats_balance) { 3_00 }
            let(:bill_reserve_balance) { 10_00 }
            let(:account_balance) { 13_00 }

            let(:subject) do
              described_class.new(
                from: account,
                to: to,
                amount_in_cents: 14_00,
                limit_type: limit_type,
                include_full_available_account_balance: true,
                process_now: true
              )
            end

            it 'returns errors' do
              expect(subject.errors).to eq(
                [
                  {
                    amount_in_cents:
                      'Your account balance is $13.00, and is not enough to send this check today.'
                  }
                ]
              )
            end
          end

          context 'bill reserve is included & bill reserve covers it' do
            let(:ats_balance) { 3_00 }
            let(:bill_reserve_balance) { 1_00 }
            let(:account_balance) { 4_00 }

            let(:subject) do
              described_class.new(
                from: account,
                to: to,
                amount_in_cents: 4_00,
                limit_type: limit_type,
                include_full_available_account_balance: true,
                process_now: true
              )
            end

            it 'does not return errors' do
              expect(subject.errors).to be_empty
            end
          end
        end

        context 'process_now is false and account balance is sufficient' do
          let(:account_balance) { 100_00 }
          let(:process_now) { false }

          it 'does not return errors' do
            expect(subject.errors).to be_empty
          end
        end
      end

      it 'returns errors if the amount will exceed limit' do
        create(
          :transfer,
          account: account,
          amount_in_cents: 1500,
          to: to,
          from: from,
          process_on: Date.current
        )
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your check-issuing limit for #{date}."
            }
          ]
        )
      end
    end

    context 'for a zeta-pay transfer' do
      let(:transfer) do
        create(
          :transfer,
          creator: user,
          from: account,
          to: indie_account,
          amount_in_cents: 500_00,
          context: 'paysomeone',
          limit_type: Transfer::ZETA_PAY_KEY,
          process_on: Date.current
        )
      end
      let!(:indie_account) do
        create(
          :account,
          :individual,
          :zeta_pay_eligible,
          owners: [user.partners.first]
        )
      end
      let(:from) { account }
      let(:to) { indie_account }
      let(:limit_type) { 'zeta_pay' }

      it 'does not return errors if the amount will not exceed limit' do
        expect(subject.errors).to be_empty
      end

      it 'returns errors if the amount will exceed limit' do
        transfer
        expect(subject.errors).to eq(
          [
            {
              amount_in_cents:
                "Sorry, this is over your Zeta Pay limit for #{date}."
            }
          ]
        )
      end
    end
  end
end
