require 'rails_helper'

RSpec.describe Accounts::RiskUpdater do
  describe '.enqueue' do
    let!(:account) do
      create(:account, risk_score: Accounts::RiskUpdater::LOWEST_RISK)
    end
    let!(:to_enqueue) do
      accounts = []
      5.times do
        accounts <<
          create(
            :account,
            last_updated_at: 8.hours.ago,
            risk_score: Accounts::RiskUpdater::STANDARD_RISK
          )
      end
      accounts
    end

    it 'it enqueues a job for the expected accounts' do
      to_enqueue
        .map(&:id)
        .map do |id|
          expect(Accounts::RiskUpdaterJob).to receive(:perform_later).with(
            id: id
          )
        end
      expect(Accounts::RiskUpdaterJob).to_not receive(:perform_later).with(
                                                id: account.id
                                              )
      described_class.enqueue
    end
  end

  describe '#process' do
    let(:process) { described_class.new(account: account).process }

    context 'for an account already at minimum risk' do
      let!(:account) do
        create(:account, risk_score: Accounts::RiskUpdater::LOWEST_RISK)
      end

      it 'does not recalculate the risk' do
        expect(Accounts::RiskEvaluator).to_not receive(:new)
        expect { process }.to_not change(account, :risk_score)
      end
    end

    context 'for an account not minimum risk' do
      let!(:account) do
        create(:account, risk_score: Accounts::RiskUpdater::STANDARD_RISK)
      end

      it 'updates the score if it changes' do
        e = Accounts::RiskEvaluator.new(account: account)
        expect(e).to receive(:process).and_return({ risk_score: 'min' })
        expect(Accounts::RiskEvaluator).to receive(:new).with(
          account: account
        ).and_return e

        expect { process }.to change(account, :risk_score)
          .from('standard')
          .to('min')
      end

      it 'records a system log when it changes' do
        expect_any_instance_of(Accounts::RiskEvaluator).to receive(:process)
          .and_return({ risk_score: 'min' })
        expect { process }.to change(SystemLog, :count)
        log = SystemLog.where(event: 'account_risk_score_updated').last
        expect(log).to have_attributes(
          {
            context: 'info',
            event: 'account_risk_score_updated',
            message: 'Risk changed from standard to min',
            data: {
              'risk_score' => 'min'
            },
            source: account
          }
        )
      end

      it 'triggers the limit updates' do
        account.update(risk_score: 'high')
        lu =
          Limits::Upserter.new(
            limited_object: account,
            context: LimitRestriction::RISK_UPDATED_CONTEXT
          )
        expect(lu).to receive(:process)
        expect(Limits::Upserter).to receive(:new).with(
          limited_object: account,
          context: 'risk_score_updated'
        ).and_return lu
        described_class.new(account: account).process
      end
    end
  end
end
