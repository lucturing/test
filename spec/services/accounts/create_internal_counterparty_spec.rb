require 'rails_helper'

RSpec.describe Accounts::CreateInternalCounterparty do
  let!(:account) { create(:account, tp_type: 'checking') }

  subject { described_class.new(account: account) }

  describe '#create', :include_vault_client do
    context 'account is not yet persisted' do
      let!(:account) { build(:account) }

      it 'logs an error' do
        expect { subject.create }.to(
          change { ErrorLog.last }
            .from(nil)
            .to(
              an_object_having_attributes(
                source: account,
                message:
                  'Internal Counterparty registration encountered errors',
                location: "#{described_class}#create",
                data: {
                  'errors' =>
                    'Cannot create internal counterparty before account is persisted'
                }
              )
            )
        )
      end
    end

    context 'successful TP response' do
      it "populates the account's internal counterparty" do
        expect { subject.create }.to change {
            account.reload.internal_counterparty
          }
          .from(nil)
          .to(
            an_object_having_attributes(
              class: Counterparty,
              name_on_account: account.tp_data.name,
              mask: account.account_number.last(4),
              context: Counterparty.contexts[:internal],
              bank_name: account.bank.name,
              payment_method: 'ach'
            )
          )
      end
    end

    context 'unsuccessful TP response' do
      include ActiveJob::TestHelper

      let(:counterparty_get_response) do
        Vault::Responses::TreasuryPrime.new(
          OpenStruct.new(status: 500, body: { errors: %w[oh no] }.to_json)
        )
      end

      it "does not populate the account's internal counterparty" do
        expect { subject.create }.to_not(
          change { account.reload.internal_counterparty }
        )
      end

      it 'enqueues a job to try again' do
        expect { subject.create }.to enqueue_job(
            Accounts::CreateInternalCounterpartyJob
          )
          .with(id: account.id)
          .on_queue('low')
      end
    end
  end
end
