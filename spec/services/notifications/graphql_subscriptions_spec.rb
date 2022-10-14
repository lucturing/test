require 'rails_helper'

RSpec.describe Notifications::GraphqlSubscriptions do
  let(:subscriptions) { double('WasabiSchema.subscriptions', trigger: nil) }
  before do
    allow(WasabiSchema).to receive(:subscriptions).and_return(subscriptions)
    allow_any_instance_of(Pusher::Client).to receive(:trigger).and_return true
    described_class.init
  end

  describe 'subscription to Notifications::Event::COMMENT_CREATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update on conversations' do
      expect(subscriptions).to receive(:trigger).with(
        'conversations',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::COMMENT_CREATED,
        user_id: user_id
      )
    end
  end

  describe 'subscription to Notifications::Event::COMMENT_UPDATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update on conversations' do
      expect(subscriptions).to receive(:trigger).with(
        'conversations',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::COMMENT_UPDATED,
        user_id: user_id
      )
    end
  end

  describe 'subscription to Notifications::Event::ACCOUNT_UPDATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update when balance has changed' do
      expect(subscriptions).to receive(:trigger).with(
        'accounts',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::ACCOUNT_UPDATED,
        balance_changed?: true,
        user_id: user_id
      )
    end

    it 'does not trigger a subscription update when balance is unchanged' do
      expect(WasabiSchema).to_not receive(:subscriptions)

      Notifications::Event.instrument(
        Notifications::Event::ACCOUNT_UPDATED,
        balance_changed?: false,
        user_id: user_id
      )
    end

    it 'triggers an account subscription update when account ID is present' do
      expect(subscriptions).to receive(:trigger).with(
        'account',
        { account_id: 1 },
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::ACCOUNT_UPDATED,
        balance_changed?: true,
        user_id: user_id,
        id: 1
      )
    end
  end

  describe 'subscription to Notifications::Event::BILL_PAYMENT_SAVED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update when status or amount has changed' do
      expect(subscriptions).to receive(:trigger).with(
        'accounts',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::BILL_PAYMENT_SAVED,
        affects_bill_reserve?: true,
        user_id: user_id
      )
    end

    it 'does not trigger a subscription update when status or amount is unchanged' do
      expect(WasabiSchema).to_not receive(:subscriptions)

      Notifications::Event.instrument(
        Notifications::Event::BILL_PAYMENT_SAVED,
        affects_bill_reserve?: false,
        user_id: user_id
      )
    end

    it 'triggers an account subscription update when account ID is present' do
      expect(subscriptions).to receive(:trigger).with(
        'account',
        { account_id: 1 },
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::BILL_PAYMENT_SAVED,
        affects_bill_reserve?: true,
        user_id: user_id,
        account_id: 1
      )
    end
  end

  describe 'subscription to Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update when amount has changed' do
      expect(subscriptions).to receive(:trigger).with(
        'accounts',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED,
        amount_changed?: true,
        user_id: user_id
      )
    end

    it 'does not trigger a subscription update when amount is unchanged' do
      expect(WasabiSchema).to_not receive(:subscriptions)

      Notifications::Event.instrument(
        Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED,
        amount_changed?: false,
        user_id: user_id
      )
    end
  end

  describe 'subscription to Notifications::Event::CARD_UPDATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update' do
      expect(subscriptions).to receive(:trigger).with(
        'accounts',
        {},
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::CARD_UPDATED,
        user_id: user_id
      )
    end

    it 'triggers an account subscription update when account ID is present' do
      expect(subscriptions).to receive(:trigger).with(
        'account',
        { account_id: 1 },
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED,
        amount_changed?: true,
        user_id: user_id,
        account_id: 1
      )
    end
  end

  describe 'subscription to Notifications::Event::FUNDING_OPTIONS_UPDATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update when amount has changed' do
      expect(subscriptions).to receive(:trigger).with(
        'fundingOptions',
        { account_id: 1 },
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::FUNDING_OPTIONS_UPDATED,
        user_id: user_id,
        account_id: 1
      )
    end

    context 'async is true' do
      include ActiveJob::TestHelper

      it 'schedules a subscription update job when amount has changed' do
        expect(subscriptions).to receive(:trigger).with(
          'fundingOptions',
          { account_id: 1 },
          nil,
          scope: user_id
        )

        expect do
          Notifications::Event.instrument(
            Notifications::Event::FUNDING_OPTIONS_UPDATED,
            user_id: user_id,
            account_id: 1,
            async?: true
          )
        end.to have_enqueued_job(Graphql::SubscriptionUpdaterJob).with(
          subscription_name: 'fundingOptions',
          args: {
            account_id: 1
          },
          scope: user_id
        )
        perform_enqueued_jobs(only: Graphql::SubscriptionUpdaterJob)
      end

      after do
        clear_enqueued_jobs
        clear_performed_jobs
      end
    end
  end

  describe 'subscription to Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED' do
    let(:user_id) { 1 }

    it 'triggers a subscription update for teamFeatureAdoptionLevel' do
      expect(subscriptions).to receive(:trigger).with(
        'teamFeatureAdoptionLevel',
        { id: 1 },
        nil,
        scope: user_id
      )

      Notifications::Event.instrument(
        Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED,
        user_id: user_id,
        team_id: 1
      )
    end
  end

  describe '.init' do
    context 'subscription' do
      it 'subscribes to the correct events' do
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::COMMENT_UPDATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::COMMENT_CREATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::ACCOUNT_UPDATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::GENERAL_BILL_UPDATE
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::BILL_PAYMENT_SAVED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::SUBACCOUNT_LEDGER_ITEM_SAVED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::POSSIBLE_TRAN_MODIFIED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::FUNDING_OPTIONS_UPDATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::CARD_UPDATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::FEATURE_ADOPTION_LEVEL_UPDATED
        )
        expect(Notifications::Event).to receive(:subscribe).with(
          Notifications::Event::BILL_RESERVE_UPDATED
        )

        described_class.init
      end
    end

    context 'reloading' do
      let(:message_handler) { double(:message_handler) }
      before { described_class.subscriptions[:test] = message_handler }
      after { described_class.subscriptions.delete(:test) }

      it 'does not result in duplicate subscribers on reload' do
        described_class.init
        described_class.init
        described_class.init

        expect(message_handler).to receive(:call).exactly(1).time

        Notifications::Event.instrument(:test, some: :data)
      end
    end
  end
end
