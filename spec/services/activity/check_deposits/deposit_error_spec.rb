require 'rails_helper'

RSpec.describe Activity::CheckDeposits::DepositError do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      tp_error: 'Unable to read MICR',
      tp_status: 'error'
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'check_deposit_error', meta: { id: check_deposit.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'creates an alert for the user' do
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Your check had an error'
      expect(alert.event).to eq Activity::CheckDeposits::DepositError::EVENT
      expect(alert.subtitle).to eq 'There was an error with your check image.'
      expect(alert.meta).to eq (
           { 'id' => check_deposit.id, 'grouping' => 'check_deposit' }
         )
      expect(alert.expires_at).to_not eq nil
    end

    it 'sends a push notification to the user' do
      pn =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: 'check_deposit_error'
        )
      expect(pn).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Your check had an error',
        body:
          'There was an error with your $12.34 check image. Tap here to take another photo and resend.',
        event: 'check_deposit_error',
        meta: { 'id' => check_deposit.id, grouping: 'check_deposit' },
        no_rollup: true
      ).and_return pn
      subject.process
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
