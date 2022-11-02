require 'rails_helper'
require 'support/shared_examples/an_activity'
include ApplicationHelper

RSpec.describe Activity::Goals::MilestoneReached do
  let(:user_team) { create(:team) }
  let!(:account) { create(:account) }
  let!(:team_account) do
    create(:account_team, account: account, team: user_team)
  end
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:third_partner) { create(:user, pfm_user: create(:pfm_user)) }
  let!(:fourth_partner) { create(:user, pfm_user: create(:pfm_user)) }

  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let!(:goal) do
    create(
      :goal,
      account: account,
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
      event: 'goal_milestone_reached',
      meta: {
        id: goal.id
      }
    )
  end

  let(:joint_push_title) do
    "Congrats Team #{user_team.name} you're super savers! 👏"
  end
  let(:joint_push_body) do
    "You & #{partner.first_name} have saved #{goal.funded_perc}% of your #{goal.nickname} goal."
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'no partner first name' do
      before do
        partner.pfm_user.update(first_name: nil)
        account.update(account_type: 'individual')
      end
      let(:title) { "You're killing those goals!👏🏽" }
      let(:body) { subject.alert_body }

      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:team) { user_team }
      end
    end

    context 'partner has a first name' do
      before { partner.pfm_user.update(first_name: 'Porkchop') }
      let(:title) { joint_push_title }
      let(:body) { subject.alert_body }

      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:team) { user_team }
      end
    end

    it_behaves_like 'an activity that creates a push notification' do
      let(:title) { joint_push_title }
      let(:body) { joint_push_body }
      let(:meta) do
        event.meta.merge(
          grouping: 'goals',
          alert_id: alert.id,
          team_id: user_team.id
        )
      end
    end

    context 'with two partners' do
      let!(:ownership) do
        create(:account_ownership, account: account, user: third_partner)
      end
      it 'returns the corect push body' do
        partners = [partner, third_partner]

        expect(subject.push_body).to eq(
          "You, #{partner.first_name} & #{third_partner.first_name} have saved #{goal.funded_perc}% of your #{goal.nickname} goal."
        )
      end
    end

    context 'with three partners' do
      let!(:ownership) do
        create(:account_ownership, account: account, user: third_partner)
      end
      let!(:ownership_dos) do
        create(:account_ownership, account: account, user: fourth_partner)
      end
      it 'returns the corect push body' do
        partners = [partner, third_partner, fourth_partner]

        expect(subject.push_body).to eq(
          "You, #{partner.first_name}, #{third_partner.first_name} & #{fourth_partner.first_name} have saved #{goal.funded_perc}% of your #{goal.nickname} goal."
        )
      end
    end
  end

  describe '#alert_body' do
    let(:title) { joint_push_title }
    before { partner.pfm_user.update(first_name: 'Kevin') }

    context 'when the last ledger item wasnt from a transfer' do
      before { tx.update(transfer_id: nil) }
      it 'does not create an alert or push notification' do
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count, PushRollup.count] }
        )
      end
    end

    context 'the last ledger item was from a transfer the user made' do
      it_behaves_like 'an activity that creates an alert' do
        let(:meta) { event.meta }
        let(:source) { goal }
        let(:body) do
          "You deposited $240.00 to Save Cash which means you've saved 25% of your goal 🎉."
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
          "Kevin deposited $240.00 to Save Cash which means you've saved 25% of your goal 🎉."
        end
        let(:team) { user_team }
      end
    end

    context 'with skip_milestone_notifications set to true' do
      it 'does not send a push notification and alert' do
        goal.update(skip_milestone_notifications: true)
        expect { subject.process }.to_not(
          change { [Alert.count, PushEvent.count, PushRollup.count] }
        )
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
