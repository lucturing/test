require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::CanceledNsf do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:counterparty) { create(:counterparty, creator: user) }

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
      event: 'transfer_canceled_nsf',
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

    context 'for a non recurring transfer' do
      before { allow(ActivityEvent).to receive(:create) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) do
          'There aren’t enough funds to complete your $123.45 transfer. Add more funds and try again.'
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { 'Tap for more details' }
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

    context 'for a recurring transfer' do
      let(:recurring) do
        build(
          :recurring_transfer,
          creator: user,
          amount_in_cents: 12_345,
          from: counterparty,
          to: account,
          frequency: 'semi_monthly'
        )
      end

      before do
        allow(ActivityEvent).to receive(:create)
        expect(recurring).to receive(:create_next_transfer).and_return true
        recurring.save
        transfer.update(recurring_transfer_id: recurring.id)
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) do
          'There aren’t enough funds to complete your semi monthly $123.45 transfer. Add more funds and try again.'
        end
        let(:meta) { event.meta.merge(grouping: 'transfers') }
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Transfer canceled' }
        let(:body) { 'Tap for more details' }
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

    it_behaves_like 'it creates a todo alert' do
      let(:cta) { 'Try again' }
    end
  end
end
