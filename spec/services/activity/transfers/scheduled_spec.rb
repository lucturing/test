require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::Transfers::Scheduled do
  let(:user_team) { account.team }
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:goal) do
    create(
      :goal,
      creator: partner,
      user_ids: account.user_ids,
      nickname: 'My Goal'
    )
  end
  let(:cp) do
    create(:counterparty, creator: partner, plaid_institution_name: 'Yeah Boi')
  end

  let!(:transfer) do
    create(
      :transfer,
      skip_notifications: true,
      from: account,
      to: cp,
      amount_in_cents: 12_345,
      creator: partner
    )
  end

  let(:event) do
    build :activity_event,
          user: user,
          event: 'new_scheduled_transfer',
          meta: {
            id: transfer.id
          }
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'doesnt notify if the user doesnt receive partner alerts' do
      user.team_memberships.update_all(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the user is also the creator' do
      event.user = partner
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the transfer is a book' do
      transfer.update(to: goal, provider: 'zeta_book')
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    context 'for a withdrawal' do
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { "#{partner.first_name} set up a withdrawal" }
        let(:body) do
          "#{
            partner.first_name
          } setup a onetime $123.45 withdrawal to Yeah Boi."
        end
        let(:meta) do
          event.meta.merge('id' => transfer.id, :grouping => 'transfers')
        end
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { "#{partner.first_name} set up a withdrawal" }
        let(:body) { 'Tap for more details.' }
        let(:meta) do
          event.meta.merge(
            'id' => transfer.id,
            :grouping => 'transfers',
            :alert_id => alert.id,
            :team_id => user_team.id
          )
        end
      end
    end

    context 'for an automation transfer' do
      let(:other_account) do
        create(:account, owners: [partner], name: partner.name)
      end
      let!(:payday) do
        create(
          :automation_instance,
          automation_rule:
            create(
              :automation_rule,
              automation: create(:automation, creator: partner)
            )
        )
      end
      let(:transfer) do
        create(
          :transfer,
          to: other_account,
          from: account,
          amount_in_cents: 12_345,
          creator: partner,
          source: payday
        )
      end

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { "#{partner.first_name} set up a deposit" }
        let(:body) do
          "#{partner.first_name} setup a onetime $123.45 deposit to #{partner.name}."
        end
        let(:meta) do
          event.meta.merge('id' => transfer.id, :grouping => 'transfers')
        end
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it 'does not send a push notification' do
        expect(PushNotifications::Creator).to_not receive(:new)
        subject.process
      end
    end

    context 'for a deposit' do
      before { transfer.update(from: cp, to: account) }

      it_behaves_like 'an activity that creates an alert' do
        let(:title) { "#{partner.first_name} set up a deposit" }
        let(:body) do
          "#{partner.first_name} setup a onetime $123.45 deposit from Yeah Boi."
        end
        let(:meta) do
          event.meta.merge('id' => transfer.id, :grouping => 'transfers')
        end
        let(:source) { transfer }
        let(:team) { user_team }
      end

      it_behaves_like 'an activity that creates a push notification' do
        let(:title) { "#{partner.first_name} set up a deposit" }
        let(:body) { 'Tap for more details.' }
        let(:meta) do
          event.meta.merge(
            'id' => transfer.id,
            :grouping => 'transfers',
            :alert_id => alert.id,
            :team_id => user_team.id
          )
        end
      end
    end

    context 'for a recurring transfer' do
      let(:rt) do
        create(
          :recurring_transfer,
          creator: user,
          from: transfer.from,
          to: transfer.to
        )
      end

      before { transfer.update(recurring_transfer_id: rt.id) }

      context 'monthly deposit' do
        before do
          rt.update(frequency: 'monthly')
          transfer.update(from: cp, to: account)
        end

        it_behaves_like 'an activity that creates an alert' do
          let(:title) { "#{partner.first_name} set up a deposit" }
          let(:body) do
            "#{
              partner.first_name
            } setup a monthly $123.45 deposit from Yeah Boi."
          end
          let(:meta) do
            event.meta.merge('id' => transfer.id, :grouping => 'transfers')
          end
          let(:source) { transfer }
          let(:team) { user_team }
        end

        it_behaves_like 'an activity that creates a push notification' do
          let(:title) { "#{partner.first_name} set up a deposit" }
          let(:body) { 'Tap for more details.' }
          let(:meta) do
            event.meta.merge(
              'id' => transfer.id,
              :grouping => 'transfers',
              :alert_id => alert.id,
              :team_id => user_team.id
            )
          end
        end
      end

      context 'weekly deposit' do
        before do
          rt.update(frequency: 'weekly')
          transfer.update(from: cp, to: account)
        end

        it_behaves_like 'an activity that creates an alert' do
          let(:title) { "#{partner.first_name} set up a deposit" }
          let(:body) do
            "#{
              partner.first_name
            } setup a weekly $123.45 deposit from Yeah Boi."
          end
          let(:meta) do
            event.meta.merge('id' => transfer.id, :grouping => 'transfers')
          end
          let(:source) { transfer }
          let(:team) { user_team }
        end

        it_behaves_like 'an activity that creates a push notification' do
          let(:title) { "#{partner.first_name} set up a deposit" }
          let(:body) { 'Tap for more details.' }
          let(:meta) do
            event.meta.merge(
              'id' => transfer.id,
              :grouping => 'transfers',
              :alert_id => alert.id,
              :team_id => user_team.id
            )
          end
        end
      end
    end
  end
end
