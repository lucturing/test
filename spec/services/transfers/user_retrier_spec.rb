require 'rails_helper'

RSpec.describe Transfers::UserRetrier, :include_vault_client do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let(:nowish) { Time.current.beginning_of_minute }
  subject { described_class.new(transfer: transfer, user: user) }

  before { account.update!(last_available_balance: tp_account_balance) }

  describe '#process' do
    let!(:tp_account_balance) { '20000.00' }

    context 'transfer is retryable by user' do
      let(:transfer) do
        create :transfer,
               :paysomeone,
               :ach_credit,
               status: :canceled,
               amount_in_cents: 100_00,
               processed_at: 1.day.ago,
               creator: user
      end

      it 'retries the transfer' do
        Timecop.freeze(nowish) do
          expect(subject.process).to eq transfer
          expect(transfer).to have_attributes(
            canceled_at: nil,
            cancelation_code: nil,
            canceled_by_user: nil,
            error_message: nil,
            processed_at: nowish,
            status: 'pending',
            process_on: Date.current
          )
        end
      end

      context 'book transfer that will error due to NSF' do
        let(:transfer) do
          create :transfer,
                 :internal_book,
                 status: :canceled,
                 amount_in_cents: 20_001_00,
                 processed_at: 1.day.ago,
                 creator: user,
                 from: account
        end

        it 'returns false & has errors', :aggregate_failures do
          expect(subject.process).to be false
          expect(subject.errors).to eq [
               'Could not retry due to insufficient funds.'
             ]
        end
      end

      context 'processor encounters user-retryable errors' do
        context 'account locked' do
          let!(:account) do
            user
              .accounts
              .first
              .tap do |a|
                a.update(
                  zeta_locked_at: Time.current,
                  lock_type: Accounts::Locker::HARD_KEY,
                  lock_reason: 'identity_of_customer_being_investigated'
                )
              end
          end

          it 'returns false & has errors' do
            expect(subject.process).to be false
            expect(subject.errors).to eq ['Account is currently locked.']
          end
        end

        context 'account NSF' do
          let!(:tp_account_balance) { 0 }

          it 'returns false & has errors' do
            expect(subject.process).to be false
            expect(subject.errors).to eq [
                 'Could not retry due to insufficient funds.'
               ]
          end
        end

        context 'transfer processor error' do
          before { transfer.to.blacklist }

          it 'returns false & has errors' do
            expect(subject.process).to be false
            expect(subject.errors).to eq [
                 'There was a problem processing this transfer.'
               ]
          end
        end

        context 'retryable TP error' do
          let(:ach_get_response) do
            Vault::Responses::Generic.new(
              OpenStruct.new(
                status: 500,
                body: { error: 'internal error' }.to_json
              )
            )
          end

          it 'returns the transfer & has no errors' do
            expect(subject.process).to eq transfer
            expect(subject.errors).to eq []
          end
        end

        context 'un-retryable TP error' do
          let(:ach_get_response) do
            Vault::Responses::Generic.new(
              OpenStruct.new(
                status: 400,
                body: { error: 'ach matches the counterparty' }.to_json
              )
            )
          end
          it 'returns false & has errors' do
            expect(subject.process).to be false
            expect(subject.errors).to eq [
                 'There was a problem processing this transfer.'
               ]
          end
        end
      end
    end

    context 'transfer is not retryable by user' do
      let(:transfer) do
        create :transfer, :paysomeone, :ach_credit, status: :hold, creator: user
      end

      it 'returns false & has errors' do
        expect(subject.process).to be false
        expect(subject.errors).to eq ['Transfer is not retryable.']
      end
    end
  end
end
