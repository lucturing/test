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
    end

    context '"days_since_open" == 2 in metadata' do
      let(:meta) { { days_since_open: 2, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Ready To Take the Plunge Together? 💚',
          subtitle: 'Fund your Zeta account to get your Joint Cards.',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Ready To Take the Plunge Together? 💚',
            body: 'Fund your Zeta account to get your Joint Cards.',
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
    end

    context '"days_since_open" == 5 in metadata' do
      let(:meta) { { days_since_open: 5, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'You’re almost there...',
          subtitle: 'Tap to fund your Zeta Joint account',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'You’re almost there...',
            body: 'Tap to fund your Zeta Joint account',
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
          title: 'Don’t miss out on the full experience:',
          subtitle: 'Fund your account and get your Zeta Joint Cards',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Don’t miss out on the full experience:',
            body: 'Fund your account and get your Zeta Joint Cards',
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
          title: 'Setting up goals is easy',
          subtitle:
            'Fund your Zeta Joint Account and start making progress towards your goals',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Setting up goals is easy',
            body:
              'Fund your Zeta Joint Account and start making progress towards your goals',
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
    end

    context '"days_since_open" == 22 in metadata' do
      let(:meta) { { days_since_open: 22, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: '🚨 Action Required: Debit Cards Pending',
          subtitle: 'Tap for more info',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: '🚨 Action Required: Debit Cards Pending',
            body: 'Tap for more info',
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
    end

    context '"days_since_open" == 30 in metadata' do
      let(:meta) { { days_since_open: 30, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'Your virtual card is waiting  💳',
          subtitle:
            'Fund your Zeta Joint Account and start using your virtual card!',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'Your virtual card is waiting  💳',
            body:
              'Fund your Zeta Joint Account and start using your virtual card!',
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
    end

    context '"days_since_open" == 45 in metadata' do
      let(:meta) { { days_since_open: 45, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: '⚠️ Zeta Low Balance Alert',
          subtitle: 'Tap to fund your Zeta Joint Account',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: '⚠️ Zeta Low Balance Alert',
            body: 'Tap to fund your Zeta Joint Account',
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

    context '"days_since_open" == 60 in metadata' do
      let(:meta) { { days_since_open: 60, id: account.id } }

      it 'has the correct copy for alert & push notification' do
        expect(Alert).to receive(:create).with(
          user: user,
          title: 'It’s not you, it’s us 🤷',
          subtitle:
            'Wondering where your Zeta Joint Cards are? Tap for next steps',
          event: 'account_not_yet_funded',
          team: account.team
        ).and_return alert

        expect(PushNotifications::Creator).to receive(:new)
          .with(
            user: user,
            title: 'It’s not you, it’s us 🤷',
            body:
              'Wondering where your Zeta Joint Cards are? Tap for next steps',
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
  end

  describe '#process_async' do
    it 'calls process' do
      expect(subject).to receive(:process)
      subject.process_async
    end
  end
end
