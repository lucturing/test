require 'rails_helper'

RSpec.describe Activity::Goals::MilestoneReached do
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
      target_amount_in_cents: 24_000 * 4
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
      user: user, event: 'goal_milestone_reached', meta: { id: goal.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'generates a push notification' do
      creator =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: user,
        title: "You and #{partner.first_name} are super savers!",
        body: 'You saved 25% of your Save Cash goal 🎉.',
        event: Activity::Goals::MilestoneReached::EVENT,
        meta: {
          'id' => goal.id, grouping: 'goals', alert_id: a_kind_of(Integer)
        }
      ).and_return creator
      subject.process
    end

    it 'creates an alert' do
      user.alerts.destroy_all
      expect(user.alerts.count).to eq 0
      expect { subject.process }.to change(Alert, :count).by(1)
      alert = user.reload.alerts.last
      expect(alert.title).to eq "You and #{
           partner.first_name
         } are super savers!"
      expect(alert.subtitle).to eq subject.alert_body
      expect(alert.expires_at).to_not eq nil
    end
  end

  describe '#alert_body' do
    it 'returns the correct string if the last ledger item wasnt from a transfer' do
      tx.update(transfer_id: nil)
      expect(
        subject.alert_body
      ).to eq "You've saved 25% of your Save Cash goal 🎉."
    end

    it 'returns the correct string if the last ledger item was from a transfer the user made' do
      expect(
        subject.alert_body
      ).to eq "You deposited $240.00 to Save Cash which means you've saved 25% of your goal 🎉."
    end

    it 'returns the correct string if the last ledger item was from a transfer the partner made' do
      partner.pfm_user.update(first_name: 'Kevin')
      transfer.update(creator: partner)
      expect(
        subject.alert_body
      ).to eq "Kevin deposited $240.00 to Save Cash which means you've saved 25% of your goal 🎉."
    end
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
