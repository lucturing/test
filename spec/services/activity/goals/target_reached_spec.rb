require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Goals::TargetReached do
  let(:user_team) { create(:team) }
  let(:account) { create(:account, :miser) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let!(:goal) do
    create(
      :goal,
      account: account,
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
      account: account,
      amount_in_cents: 24_000,
      transfer_id: transfer.id
    )
  end
  let!(:li) do
    create(
      :ledger_item,
      goal: goal,
      credit_amount_in_cents: 24_000,
      ending_balance_in_cents: 24_000,
      source: tx
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'goal_target_reached',
      meta: {
        id: goal.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  before { user.alerts.destroy_all }

  describe '#process' do
    let(:title) { 'Congrats, you made it! 🥳!' }
    let(:body) { subject.alert_body }

    context 'if the user doesnt have a matching alert for this goal already' do
      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:team) { user_team }
      end
    end

    context 'when partner name exists' do
      before { partner.pfm_user.update(first_name: 'Kevin') }

      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:body) do
          "You deposited $240.00 to Save Cash which means you've reached your goal!"
        end
        let(:team) { user_team }
      end
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:body) { "You and #{user.partner&.first_name} reached your goal!" }
      let(:meta) do
        event.meta.merge(
          'grouping' => 'goal_complete',
          :alert_id => alert.id,
          :team_id => user_team.id
        )
      end
      let(:priority) { 'high' }
    end

    it 'doesnt create a funding alert if the user already has been alerted' do
      expect { subject.process }.to change(Alert, :count).by(1)
      expect { subject.process }.to_not change(Alert, :count)
    end
  end

  describe '#alert_body' do
    let(:title) { 'Congrats, you made it! 🥳!' }
    before { partner.pfm_user.update(first_name: 'Kevin') }

    context 'when the last ledger item wasnt from a transfer' do
      before { tx.update(transfer_id: nil) }

      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:body) { 'You and Kevin have reached your Save Cash goal!' }
        let(:team) { user_team }
      end
    end

    context 'the last ledger item was from a transfer the user made' do
      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:body) do
          "You deposited $240.00 to Save Cash which means you've reached your goal!"
        end
        let(:team) { user_team }
      end
    end

    context 'the last ledger item was from a transfer the partner made' do
      before { transfer.update(creator: partner) }

      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:body) do
          "Kevin deposited $240.00 to Save Cash which means you've reached your goal!"
        end
        let(:team) { user_team }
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
