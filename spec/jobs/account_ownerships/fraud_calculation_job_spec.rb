require 'rails_helper'

RSpec.describe AccountOwnerships::FraudCalculationJob, type: :job do
  include ActiveJob::TestHelper

  let!(:user) { create(:user) }
  let!(:account) { create(:account, :individual, owners: [user]) }

  it 'enqueues the job' do
    expect { described_class.perform_later }.to have_enqueued_job(
      described_class
    ).on_queue('low')
  end

  describe '#perform' do
    before do
      allow_any_instance_of(AccountOwnerships::FraudRiskCalculator).to receive(
        :averages
      ).and_return(
        {
          tx_risk_last_1: 1,
          tx_risk_last_5: 2,
          tx_risk_last_10: 3,
          tx_risk_last_20: 4
        }
      )
    end

    it 'updates the relevant account ownerships fraud risk scores' do
      expect {
        described_class.new.perform(user_id: user.id, account_id: account.id)
      }.to change {
          AccountOwnership
            .find_by(user_id: user.id, account_id: account.id)
            .values_at(
              :tx_risk_last_1,
              :tx_risk_last_5,
              :tx_risk_last_10,
              :tx_risk_last_20
            )
        }
        .from([nil, nil, nil, nil])
        .to([1, 2, 3, 4])
    end

    context 'when the account ownership does not exist' do
      it 'does not raise an error' do
        expect {
          described_class.new.perform(user_id: 1234, account_id: 1234)
        }.to_not raise_error
      end

      it 'logs an error' do
        expect {
          described_class.new.perform(user_id: 1234, account_id: 1234)
        }.to change(ErrorLog, :count).by(1)
      end
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
