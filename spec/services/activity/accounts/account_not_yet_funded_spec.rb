require 'rails_helper'

RSpec.describe Activity::Accounts::AccountNotYetFunded do
  let(:account) { create(:account, team: create(:team)) }
  let!(:user) { account.users.first }

  let(:event) do
    ActivityEvent.new(user: user, event: 'account_not_yet_funded', meta: meta)
  end
  let!(:device_token) { create(:device_token, user: user) }

  let(:meta) { { id: account.id } }
  let(:subject) { described_class.new(activity_event: event) }

  describe 'constants' do
    it 'has the correct value for EVENT' do
      expect(described_class::EVENT).to eq 'account_not_yet_funded'
    end
  end

  describe '#process' do
    let(:alert) { create :alert }
    let(:push_creator) do
      instance_double('PushNotifications::Creator', create: nil)
    end

    context 'no "days_since_open" present in metadata' do
      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Fund your account',
          subtitle: 'Tap here to get started funding your Zeta account',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Fund your account',
            body: 'Tap here to get started funding your Zeta account',
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)
        subject.process
      end
    end

    context '"days_since_open" == 1 in metadata' do
      let(:meta) { { days_since_open: 1, id: account.id } }

      it 'only sends a journey' do
        expect(Alert).to_not receive(:create)
        expect(PushNotifications::Creator).to_not receive(:new)
        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_2_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_2_unfunded'
        ).and_return mail_obj

        subject.process
      end

      it 'does not send the journey, alerts or push notifs for individual accounts' do
        account.update(account_type: 'individual')
        expect(Alert).to_not receive(:create)
        expect(PushNotifications::Creator).to_not receive(:new)
        expect(Mailchimp::Journeys).to_not receive(:new)

        subject.process
      end
    end

    context '"days_since_open" == 2 in metadata' do
      let(:meta) { { days_since_open: 2, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: "Is Team #{account.team.name} ready to take the plunge? 💚",
          subtitle: 'Fund your Zeta account to get your cards.',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: "Is Team #{account.team.name} ready to take the plunge? 💚",
            body: 'Fund your Zeta account to get your cards.',
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)

        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_3_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_3_unfunded'
        ).and_return mail_obj
        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct title' do
          expect(subject.title).to eq("Don't forget your debit card 💳")
        end

        it 'has the correct body' do
          expect(subject.body).to eq(
            'Fund your account so we can ship your card.'
          )
        end
      end
    end

    context '"days_since_open" == 5 in metadata' do
      let(:meta) { { days_since_open: 5, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'You’re almost there...',
          subtitle: "Tap to fund Team #{account.team.name} account.",
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'You’re almost there...',
            body: "Tap to fund Team #{account.team.name} account.",
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)
        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct body' do
          expect(subject.body).to eq('Tap to fund your personal Zeta account.')
        end
      end
    end

    context '"days_since_open" == 7 in metadata' do
      let(:meta) { { days_since_open: 7, id: account.id } }

      it 'only sends a journey' do
        expect(Alert).to_not receive(:create)
        expect(PushNotifications::Creator).to_not receive(:new)
        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_4_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_4_unfunded'
        ).and_return mail_obj

        subject.process
      end
    end

    context '"days_since_open" == 10 in metadata' do
      let(:meta) { { days_since_open: 10, id: account.id } }

      it 'only sends a journey' do
        expect(Alert).to_not receive(:create)
        expect(PushNotifications::Creator).to_not receive(:new)
        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_5_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_5_unfunded'
        ).and_return mail_obj

        subject.process
      end
    end

    context '"days_since_open" == 12 in metadata' do
      let(:meta) { { days_since_open: 12, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: "Don't miss out 😩",
          subtitle: 'Fund your account to get your Zeta debit card.',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: "Don't miss out 😩",
            body: 'Fund your account to get your Zeta debit card.',
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)
        subject.process
      end
    end

    context '"days_since_open" == 15 in metadata' do
      let(:meta) { { days_since_open: 15, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Go for the goal 🏅',
          subtitle:
            "Fund your Zeta account and start making progress towards Team #{account.team.name.possessive} goals.",
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Go for the goal 🏅',
            body:
              "Fund your Zeta account and start making progress towards Team #{account.team.name.possessive} goals.",
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)

        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_6_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_6_unfunded'
        ).and_return mail_obj

        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct title' do
          expect(subject.title).to eq('Have goals? We got you 🤜 🤛')
        end

        it 'has the correct body' do
          expect(subject.body).to eq(
            "Fund your Zeta account and let's make progress."
          )
        end
      end
    end

    context '"days_since_open" == 22 in metadata' do
      let(:meta) { { days_since_open: 22, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title:
            "🚨 Action Required: Team #{account.team.name} Debit Cards Pending",
          subtitle: 'Fund your account, so we can ship your card.',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title:
              "🚨 Action Required: Team #{account.team.name} Debit Cards Pending",
            body: 'Fund your account, so we can ship your card.',
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)

        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_7_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_7_unfunded'
        ).and_return mail_obj

        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct title' do
          expect(subject.title).to eq(
            "🚨 Action Required: #{user.first_name.possessive} Debit Card Pending"
          )
        end
      end
    end

    context '"days_since_open" == 30 in metadata' do
      let(:meta) { { days_since_open: 30, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title:
            "Team #{account.team.name.possessive} virtual cards are waiting  💳",
          subtitle:
            'Fund your Zeta Joint Account and start using your virtual cards!',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title:
              "Team #{account.team.name.possessive} virtual cards are waiting  💳",
            body:
              'Fund your Zeta Joint Account and start using your virtual cards!',
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)

        mail_obj =
          Mailchimp::Journeys.new(
            user: user,
            journey_name: 'welcome_pt_8_unfunded'
          )
        expect(mail_obj).to receive(:process).and_call_original
        expect(Mailchimp::Journeys).to receive(:new).with(
          user: user,
          journey_name: 'welcome_pt_8_unfunded'
        ).and_return mail_obj

        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct title' do
          expect(subject.title).to eq('Did you know? 🤔')
        end

        it 'has the correct body' do
          expect(subject.body).to eq(
            'You can start using your virtual card. Simply tap to add funds.'
          )
        end
      end
    end

    context '"days_since_open" == 45 in metadata' do
      let(:meta) { { days_since_open: 45, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: '⚠️ Low Balance Alert',
          subtitle: "Tap to fund your Team #{account.team.name} Zeta Account.",
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: '⚠️ Low Balance Alert',
            body: "Tap to fund your Team #{account.team.name} Zeta Account.",
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)
        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct body' do
          expect(subject.body).to eq(
            'Tap to add funds to your personal Zeta account.'
          )
        end
      end
    end

    context '"days_since_open" == 60 in metadata' do
      let(:meta) { { days_since_open: 60, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'It’s not you, it’s us 🤷',
          subtitle:
            "Wondering where your Team #{account.team.name} cards are? Tap for next steps.",
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'It’s not you, it’s us 🤷',
            body:
              "Wondering where your Team #{account.team.name} cards are? Tap for next steps.",
            event: 'account_not_yet_funded',
            meta: {
              :grouping => 'overview',
              :alert_id => alert.id,
              'id' => account.id,
              :team_id => account.team.id
            }
          )
          .and_return(push_creator)

        expect(push_creator).to receive(:create)
        subject.process
      end

      context 'with an individual account' do
        before { account.update(account_type: 'individual') }

        it 'has the correct title' do
          expect(subject.title).to eq("Dude, where's my card? 🤷")
        end

        it 'has the correct body' do
          expect(subject.body).to eq(
            'Wondering where your personal Zeta debit card is? Tap for next steps.'
          )
        end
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
