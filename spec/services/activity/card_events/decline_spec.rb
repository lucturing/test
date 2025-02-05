require 'rails_helper'
require 'support/shared_examples/an_activity'

RSpec.describe Activity::CardEvents::Decline do
  let_it_be(:account) { create :account }
  let_it_be(:user_team) { account.team }
  let_it_be(:user) { account.users.first }
  let_it_be(:push_token) { create(:device_token, user:) }
  let_it_be(:card) { create :card, account:, user: }

  let_it_be(:card_event) do
    create(
      :card_event,
      :decline,
      card:,
      amount_in_cents: -30_00,
      trace_id: '123abc',
      clean_name: 'Amazon'
    )
  end

  let(:event) do
    ActivityEvent.new(
      user:,
      event: 'card_declined',
      meta: {
        id: card_event.id
      }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe 'eligible?' do
    it 'returns false if the card event isnt denied' do
      card_event.update(status: 'approved')
      expect(subject.eligible?).to eq false
    end

    it 'returns false if the account the card is for is closed' do
      account.update(closed_at: Time.current)
      expect(subject.eligible?).to eq false
    end

    it 'returns true if denied and account not closed' do
      expect(subject.eligible?).to eq true
    end
  end

  describe '#process' do
    it 'verifies eligibility' do
      expect(subject).to receive(:eligible?)
      subject.process
    end

    context 'alert' do
      before { card_event.update(decline_reason: 'nsf') }
      it_behaves_like 'an activity that creates an alert' do
        let(:title) { '⚠️ Action Required: Insufficient funds' }
        let(:body) do
          "Your Team #{account.team.name} balance is too low for your #{card_event.clean_name} purchase with your debit card ending in #{card.last_four}. Tap here to make a deposit."
        end
        let(:source) { card }
        let(:meta) do
          event.meta.merge(
            grouping: subject.grouping,
            reason: 'nsf',
            card_id: card.id,
            last_four: card.last_four
          )
        end
        let(:team) { user_team }
      end
    end

    it 'creates a push notification for the decline reason' do
      creator =
        PushNotifications::Creator.new(
          user:,
          title: '',
          body: '',
          event: ''
        )
      expect(creator).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user:,
        title: subject.title,
        body: subject.body,
        event: 'card_declined',
        no_rollup: true,
        deliver_now: true,
        meta: {
          grouping: subject.grouping,
          alert_id: a_kind_of(Integer),
          card_id: card.id,
          last_four: card.last_four,
          team_id: account.team.id
        },
        priority: 'high'
      ).and_return creator
      subject.process
    end

    it 'doesnt send more than one push for the decline reason today' do
      expect { subject.process }.to change(PushEvent, :count).by(1)
      expect { subject.process }.to_not change(PushEvent, :count)
    end
  end

  describe '#title' do
    it 'returns the expected title for invalid cvv' do
      card_event.update(decline_reason: 'Invalid CVV')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for incorrect pin' do
      card_event.update(decline_reason: 'Incorrect PIN')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for avs' do
      card_event.update(decline_reason: 'AVS Decline')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for bad expiry' do
      card_event.update(decline_reason: 'Card Expiration Mismatch')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for limit exceeded' do
      card_event.update(
        decline_reason: 'Denied by Card Controls: Usage Limit Reached'
      )
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for suspended' do
      card_event.update(decline_reason: 'Card Suspended')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for anything else' do
      card_event.update(decline_reason: 'other')
      expect(subject.title).to eq '⚠️ Card Declined'
    end
    it 'returns the expected title for NSF' do
      card_event.update(decline_reason: 'NSF')
      expect(subject.title).to eq '⚠️ Action Required: Insufficient funds'
    end
    it 'returns the expected title for unactivated' do
      card_event.update(decline_reason: 'Card Not Active')
      expect(subject.title).to eq '⚠️ Action Required: Activate Card'
    end
  end

  describe '#body' do
    let(:generic) do
      'Your transaction at Amazon was declined because the information was incorrect. Try again or tap here to message your Concierge.'
    end

    it 'returns the expected body for blocked merchant' do
      card_event.update(
        decline_reason: 'Denied By Card Controls: Blocked Merchant'
      )
      expect(
        subject.body
      ).to eq "Your card declined at Amazon because your Team #{account.team.name} balance is too low. Tap here to make a deposit."
    end

    it 'returns the expected body for blocked gas station merchant' do
      merchant = create(:merchant, mcc: '5542')
      card_event.update(
        decline_reason: 'Denied By Card Controls: Blocked Merchant',
        merchant:
      )
      expect(
        subject.body
      ).to eq "Your card declined at Amazon because your Team #{account.team.name} account balance is not sufficient for a self service pump authorization. Please prepay for gas inside the store instead."
    end
    it 'returns the expected body for invalid cvv' do
      card_event.update(decline_reason: 'Invalid CVV')
      expect(
        subject.body
      ).to eq "Your debit card ending in #{card.last_four} was declined at Amazon because the CVV was incorrect. Double-check your card details and try again."
    end
    it 'returns the expected body for incorrect pin' do
      card_event.update(decline_reason: 'Incorrect PIN')
      expect(
        subject.body
      ).to eq "Your debit card ending in #{card.last_four} was declined at Amazon because the PIN was incorrect. Double-check your card details and try again."
    end
    it 'returns the expected body for avs' do
      card_event.update(decline_reason: 'AVS Decline')
      expect(
        subject.body
      ).to eq "Your debit card ending in #{card.last_four} was declined at Amazon because the address was incorrect. Double-check your card details and try again."
    end
    it 'returns the expected body for bad expiry' do
      card_event.update(decline_reason: 'Card Expiration Mismatch')
      expect(
        subject.body
      ).to eq "Your debit card ending in #{card.last_four} was declined at Amazon because the expiry date was incorrect. Double-check your card details and try again."
    end
    it 'returns the expected body for limit exceeded' do
      card_event.update(
        decline_reason: 'Denied by Card Controls: Usage Limit Reached'
      )
      expect(
        subject.body
      ).to eq 'Your transaction at Amazon will put you over your $2,500.00 debit card limit.'
    end
    it 'returns the expected body for suspended' do
      card_event.update(decline_reason: 'Card Suspended')
      expect(
        subject.body
      ).to eq "Your Team #{account.team.name} card ending in #{card.last_four} is suspended and cannot be used at Amazon. Tap here for more information."
    end
    it 'returns the expected body for anything else' do
      card_event.update(decline_reason: 'other')
      expect(subject.body).to eq generic
    end
    it 'returns the expected body for NSF' do
      card_event.update(decline_reason: 'NSF')
      expect(
        subject.body
      ).to eq "Your Team #{account.team.name} balance is too low for your #{card_event.clean_name} purchase with your debit card ending in #{card.last_four}. Tap here to make a deposit."
    end
    it 'returns the expected body for unactivated' do
      card_event.update(decline_reason: 'Card Not Active')
      expect(
        subject.body
      ).to eq "Tap here to activate your Team #{account.team.name} card ending in #{card.last_four} to use it at Amazon."
    end

    context 'for a personal account' do
      before { account.update!(account_type: 'individual') }

      it 'returns the expected body for unactivated' do
        card_event.update(decline_reason: 'Card Not Active')
        expect(
          subject.body
        ).to eq "Tap here to activate your Personal Account card ending in #{card.last_four} to use it at Amazon."
      end
      it 'returns the expected body for NSF' do
        card_event.update(decline_reason: 'NSF')
        expect(
          subject.body
        ).to eq "Your Personal Account balance is too low for your #{card_event.clean_name} purchase with your debit card ending in #{card.last_four}. Tap here to make a deposit."
      end
      it 'returns the expected body for blocked merchant' do
        card_event.update(
          decline_reason: 'Denied By Card Controls: Blocked Merchant'
        )
        expect(
          subject.body
        ).to eq 'Your card declined at Amazon because your Personal Account balance is too low. Tap here to make a deposit.'
      end
    end
  end

  describe '#grouping' do
    it 'returns the expected grouping for invalid cvv' do
      card_event.update(decline_reason: 'Invalid CVV')
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for incorrect pin' do
      card_event.update(decline_reason: 'Incorrect PIN')
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for avs' do
      card_event.update(decline_reason: 'AVS Decline')
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for bad expiry' do
      card_event.update(decline_reason: 'Card Expiration Mismatch')
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for limit exceeded' do
      card_event.update(
        decline_reason: 'Denied by Card Controls: Usage Limit Reached'
      )
      expect(subject.grouping).to eq 'messages'
    end
    it 'returns the expected grouping for suspended virtual card' do
      card.update(modality: 'virtual')
      card_event.update(decline_reason: 'Card Suspended')
      expect(subject.grouping).to eq 'virtual_cards'
    end
    it 'returns the expected grouping for suspended physical card' do
      card.update(modality: 'physical')
      card_event.update(decline_reason: 'Card Suspended')
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for anything else' do
      card_event.update(decline_reason: 'other')
      expect(subject.grouping).to eq 'messages'
    end
    it 'returns the expected grouping for blocked merchant' do
      card_event.update(
        decline_reason: 'Denied by Card Controls: Blocked Merchant'
      )
      expect(subject.grouping).to eq 'physical_cards'
    end
    it 'returns the expected grouping for NSF' do
      card_event.update(decline_reason: 'NSF')
      expect(subject.grouping).to eq 'move_money'
    end
    it 'returns the expected grouping for unactivated virtual card' do
      card.update(modality: 'virtual')
      card_event.update(decline_reason: 'Card Not Active')
      expect(subject.grouping).to eq 'virtual_cards'
    end
    it 'returns the expected grouping for unactivated physical card' do
      card.update(modality: 'physical')
      card_event.update(decline_reason: 'Card Not Active')
      expect(subject.grouping).to eq 'physical_cards'
    end
  end
end
