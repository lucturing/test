require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CheckDeposits::ReturnedError do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      tp_error: 'Unable to read MICR',
      tp_status: 'returned',
      account: account
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'check_deposit_returned',
      meta: { id: check_deposit.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'for the deposit owner' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Alert: Check deposit issue' }
        let(:body) do
          'The check you deposited was returned by the issuing bank.'
        end
        let(:meta) { event.meta.merge(grouping: 'check_deposit') }
        let(:source) { check_deposit }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { '⚠️ Alert: Check deposit issue' }
        let(:body) { 'Tap for more details' }
        let(:meta) do
          event.meta.merge(alert_id: alert.id, grouping: 'check_deposit')
        end
        let(:no_rollup) { true }
        let(:priority) { 'high' }
      end

      it 'sends an email' do
        mailer =
          CheckDepositMailer.error(check_deposit: check_deposit, user: user)
        expect(mailer).to receive(:deliver)
        expect(CheckDepositMailer).to receive(:error).with(
          check_deposit: check_deposit, user: user
        ).and_return mailer

        subject.process
      end
    end

    context 'for the partner' do
      let(:event) do
        ActivityEvent.new(
          user: partner,
          event: 'check_deposit_error',
          meta: { id: check_deposit.id }
        )
      end

      it 'does not creates an alert for the partner' do
        expect { subject.process }.to_not change(Alert, :count)
      end

      it 'does not send a push notification to the partner' do
        expect(PushNotifications::Creator).to_not receive(:new)
        subject.process
      end
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
