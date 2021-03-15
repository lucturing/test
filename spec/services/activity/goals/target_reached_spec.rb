require 'rails_helper'

RSpec.describe Activity::Goals::TargetReached do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let!(:goal) do
    create(
      :goal,
      user_ids: [user.id],
      creator: user,
      nickname: 'Save Cash',
      target_amount_in_cents: 20_000
    )
  end
  let!(:transfer) do
    create(
      :transfer,
      from: create(:counterparty, creator: user),
      amount_in_cents: 24_000,
      creator: user,
      to: goal
    )
  end
  let(:tx) do
    create(
      :tran,
      account: account, amount_in_cents: 24_000, transfer_id: transfer.id
    )
  end
  let!(:li) do
    create(
      :goal_ledger_item,
      goal: goal,
      credit_amount_in_cents: 24_000,
      ending_balance_in_cents: 24_000,
      source: tx
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user, event: 'goal_target_reached', meta: { id: goal.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.alerts.destroy_all }

  describe '#process' do
    it 'creates an alert for the user if they dont have a matching one for that goal' do
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq 'Congrats, you made it! 🥳'
      expect(alert.subtitle).to eq subject.alert_body
      expect(alert.event).to eq Activity::Goals::TargetReached::EVENT
      expect(alert.meta).to eq({ 'id' => goal.id })
      expect(alert.source).to eq goal
    end

    it 'properly uses the partner name if there is one' do
      partner = create(:user)
      Relationship.create_couple(user: user, partner: partner)
      subject.process
      alert = user.reload.alerts.last
      expect(
        alert.subtitle
      ).to eq "You deposited $240.00 to Save Cash which means you've reached your goal! Tap to celebrate with #{
           partner.first_name
         }. 🥂"
    end

    it 'generates a push notification' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: 'Congrats, you made it! 🥳',
        body:
          "Save Cash goal is at #{goal.funded_perc}%. Tap to celebrate with #{
            user.partner.first_name
          }.",
        event: Activity::Goals::TargetReached::EVENT,
        meta: {
          'id' => goal.id,
          'grouping' => 'goal_complete',
          alert_id: a_kind_of(Integer)
        }
      ).and_return creator
      subject.process
    end

    it 'doesnt create a funding alert if the user already has been alerted' do
      expect { subject.process }.to change(Alert, :count).by(1)
      expect { subject.process }.to_not change(Alert, :count)
    end
  end

  describe '#alert_body' do
    before { partner.pfm_user.update(first_name: 'Kevin') }

    it 'returns the correct string if the last ledger item wasnt from a transfer' do
      tx.update(transfer_id: nil)
      expect(
        subject.alert_body
      ).to eq 'Save Cash goal is at 120%. Tap to celebrate with Kevin. 🥂'
    end

    it 'returns the correct string if the last ledger item was from a transfer the user made' do
      expect(
        subject.alert_body
      ).to eq "You deposited $240.00 to Save Cash which means you've reached your goal! Tap to celebrate with Kevin. 🥂"
    end

    it 'returns the correct string if the last ledger item was from a transfer the partner made' do
      partner.pfm_user.update(first_name: 'Kevin')
      transfer.update(creator: partner)
      expect(
        subject.alert_body
      ).to eq "Kevin deposited $240.00 to Save Cash which means you've reached your goal! Tap to celebrate with Kevin. 🥂"
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
