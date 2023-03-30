require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::Canceled do
  let(:user_team) { account.team }
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:counterparty) { create(:counterparty, creator: user, name: 'Chime') }

  let(:transfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      amount_in_cents: 12_345,
      creator: user,
      process_on: Date.current
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'transfer_canceled',
      meta: {
        id: transfer.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'sends the user an email' do
      mailer = TransferMailer.error(transfer: transfer, user: user)
      expect(mailer).to receive(:deliver)
      expect(TransferMailer).to receive(:error).with(
        transfer: transfer,
        user: user
      ).and_return mailer

      subject.process
    end

    context 'for a regular transfer' do
      before { allow(ActivityEvent).to receive(:create) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { 'Your transfer was canceled.' }
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { 'Your transfer was canceled.' }
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for a plaid auto verif failed' do
      before do
        transfer.update(
          cancelation_code: Transfer::PLAID_AUTO_VERIF_FAILED_CODE
        )
        allow(ActivityEvent).to receive(:create)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Transfer Delayed' }
        let(:body) do
          'We need more time to verify your Chime account. Your $123.45 transfer will process tomorrow.'
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Transfer Delayed' }
        let(:body) do
          'We need more time to verify your Chime account. Your $123.45 transfer will process tomorrow.'
        end
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for a plaid manual verif failed' do
      before do
        transfer.update(
          cancelation_code: Transfer::PLAID_MANUAL_VERIF_FAILED_CODE
        )
        allow(ActivityEvent).to receive(:create)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Verification needed' }
        let(:body) do
          "Don't let your micro deposits expire. Verify your Chime account now, and start sharing Zeta."
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Verification needed' }
        let(:body) do
          "Don't let your micro deposits expire. Verify your Chime account now, and start sharing Zeta."
        end
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for a NSF failed for a transfer that wont retry' do
      before do
        transfer.update(
          cancelation_code: Transfer::NSF_FAILED_CODE,
          retry_on_cancel: false
        )
        allow(ActivityEvent).to receive(:create)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your transfer was canceled' }
        let(:body) do
          'Your Chime account balance was less than your $123.45 transfer.'
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your transfer was canceled' }
        let(:body) do
          'Your Chime account balance was less than your $123.45 transfer.'
        end
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for a NSF failed for a transfer that will retry' do
      before do
        transfer.update(cancelation_code: Transfer::NSF_FAILED_CODE)
        allow(ActivityEvent).to receive(:create)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Your transfer was canceled' }
        let(:body) do
          "Your Chime account balance was less than your $123.45 transfer. Don't worry, we'll try again tomorrow. Tap here if you need to edit your transfer."
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Your transfer was canceled' }
        let(:body) do
          "Your Chime account balance was less than your $123.45 transfer. Don't worry, we'll try again tomorrow. Tap here if you need to edit your transfer."
        end
        let(:meta) do
          event.meta.merge(
            alert_id: alert.id,
            grouping: 'transfers',
            team_id: user_team.id
          )
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end
    end

    context 'for the partner' do
      it 'creates an ActivityEvent for the partner' do
        expect { subject.process }.to change {
          Alert.where(
            user: partner,
            event: Activity::Transfers::PartnerErrored::EVENT
          ).count
        }
      end
    end
  end
end
