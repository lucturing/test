require 'rails_helper'

RSpec.describe Fraud::AccountMccRestrictionUpdater do
  include ActiveJob::TestHelper
  let!(:account) do
    create :account, last_available_balance: 50_000, closed_at: nil
  end
  let!(:user) { account.users.first }

  let(:subject) { described_class.new(account: account) }

  let!(:card) do
    create(
      :card,
      :physical,
      :activated,
      account: account,
      user: user,
      bank_client: 'fbo',
      last_four: '1234'
    )
  end

  let(:gas_station_code) do
    [Fraud::AccountMccRestrictionUpdater::GAS_STATION_CODE]
  end

  describe '#process' do
    context 'accounts last available balance is below 50 dollars' do
      it 'will not update if the card is terminated' do
        card.update(status: 'terminated')
        subject.process
        expect(card.limit_restrictions.first.reload.restricted_mccs).to eq []
      end

      it 'updates mcc code on all non terminated cards on the account' do
        account.update(last_available_balance: 100)
        subject.process
        expect(
          card.limit_restrictions.first.reload.restricted_mccs
        ).to eq gas_station_code
      end

      it 'triggers a TP sync for every limit restriction' do
        account.update(last_available_balance: 100)
        expect { subject.process }.to enqueue_job(::Limits::SyncJob)
          .with(limit_restriction_id: card.limit_restrictions.first.id)
          .twice # one backup, one immediate
      end

      context 'with an account with 50 dollars or more' do
        it 'does not update the card limits' do
          account.update(last_available_balance: 50000.1)
          subject.process
          expect(card.limit_restrictions.first.reload.restricted_mccs).to eq []
        end

        it 'updates the restricted_mccs back to an empty array if the account balance is over 50' do
          account.update(last_available_balance: 50000.1)
          card.limit_restrictions.update_all(restricted_mccs: gas_station_code)
          subject.process
          expect(card.limit_restrictions.first.reload.restricted_mccs).to eq []
        end

        it 'triggers a TP sync for every changed limit restriction' do
          account.update(last_available_balance: 50000.1)
          card.limit_restrictions.update_all(restricted_mccs: gas_station_code)

          expect { subject.process }.to enqueue_job(::Limits::SyncJob)
            .with(limit_restriction_id: card.limit_restrictions.first.id)
            .twice # one backup, one immediate
        end

        it 'does not trigger a TP sync when limit restrictions dont change' do
          account.update(last_available_balance: 50000.1)
          card.limit_restrictions.update_all(restricted_mccs: [])

          expect { subject.process }.to_not enqueue_job(::Limits::SyncJob)
        end
      end
    end
  end

  describe '#restricted_mccs' do
    it 'returns the mcc code' do
      account.update(last_available_balance: 100)
      expect(subject.restricted_mccs).to eq gas_station_code
    end

    it 'returns an empty array' do
      account.update(last_available_balance: 50000.1)
      expect(subject.restricted_mccs).to eq []
    end
  end

  after do
    clear_enqueued_jobs
    clear_performed_jobs
  end
end
