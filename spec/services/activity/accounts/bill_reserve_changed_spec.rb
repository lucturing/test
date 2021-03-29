require 'rails_helper'

RSpec.describe Activity::Accounts::BillReserveChanged do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let!(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'bill_reserve_changed', meta: { id: account.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'contants' do
    it 'has the correct value for EVENT' do
      expect(
        Activity::Accounts::BillReserveChanged::EVENT
      ).to eq 'bill_reserve_changed'
    end
  end

  describe '#process' do
    before do
      allow_any_instance_of(Account).to receive(:balances).and_return OpenStruct
                                      .new(available_checking_balance: 12_345)
    end
    it 'creates a push notification to the user' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Your bill reserve was set.',
        body:
          "#{
            user.partner.first_name
          } set a bill reserve target. Your new available to spend is $123.45. 🧾",
        event: Activity::Accounts::BillReserveChanged::EVENT,
        meta: {
          'id' => account.id,
          grouping: 'bill_reserve',
          alert_id: a_kind_of(Integer)
        }
      ).and_return creator
      subject.process
    end

    it 'creates an alert for the user' do
      Timecop.freeze do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Your bill reserve was set.',
          subtitle: "#{partner.first_name} set a bill reserve target.",
          event: Activity::Accounts::BillReserveChanged::EVENT,
          expires_at: 5.days.from_now
        ).and_call_original
        subject.process
      end
    end
  end

  describe '#process_async' do
    it 'calls enqueue the job' do
      expect(event).to receive(:id).and_return 123
      expect(Activity::AsyncProcessJob).to receive(:perform_later).with(
        activity_event_id: 123
      )
      subject.process_async
    end
  end
end
