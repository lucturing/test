require 'rails_helper'

RSpec.describe Activity::Transfers::Scheduled do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:goal) do
    create(
      :goal,
      creator: user, user_ids: account.user_ids, nickname: 'My Goal'
    )
  end
  let(:cp) do
    create(:counterparty, creator: user, plaid_institution_name: 'Yeah Boi')
  end

  let(:transfer) do
    create(
      :transfer,
      from: account, to: cp, amount_in_cents: 12_345, creator: partner
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: partner, event: 'new_scheduled_transfer', meta: { id: transfer.id }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    before { partner.update(push_partner_alerts: true) }

    it 'doesnt notify if the user doesnt receive partner alerts' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the user is also the creator' do
      event.user = user
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'doesnt notify if the transfer is a book' do
      transfer.update(to: goal)
      expect(PushNotifications::Creator).to_not receive(:new)
      subject.process
    end

    it 'sends a push notification with expected args for a withdrawal' do
      pn =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(pn).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: partner,
        title: "#{partner.first_name} setup a withdrawal",
        body:
          "#{
            partner.first_name
          } setup a onetime $123.45 withdrawal to Yeah Boi. Tap to view.",
        event: 'new_scheduled_transfer',
        meta: { 'id' => transfer.id, grouping: 'transfers' }
      ).and_return pn
      subject.process
    end

    it 'sends a push notification with expected args for a deposit' do
      transfer.update(from: cp, to: account)
      pn =
        PushNotifications::Creator.new(
          user: user, title: '', body: '', event: '', meta: {}
        )
      expect(pn).to receive(:create)
      expect(PushNotifications::Creator).to receive(:new).with(
        user: partner,
        title: "#{partner.first_name} setup a deposit",
        body:
          "#{
            partner.first_name
          } setup a onetime $123.45 deposit from Yeah Boi. Tap to view.",
        event: 'new_scheduled_transfer',
        meta: { 'id' => transfer.id, grouping: 'transfers' }
      ).and_return pn
      subject.process
    end

    context 'for a recurring transfer' do
      let(:rt) do
        create(
          :recurring_transfer,
          creator: user, from: transfer.from, to: transfer.to
        )
      end

      before { transfer.update(recurring_transfer_id: rt.id) }

      it 'sends a push notification with expected args for a monthly' do
        rt.update(frequency: 'monthly')
        transfer.update(from: cp, to: account)
        pn =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: '', meta: {}
          )
        expect(pn).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: partner,
          title: "#{partner.first_name} setup a deposit",
          body:
            "#{
              partner.first_name
            } setup a monthly $123.45 deposit from Yeah Boi. Tap to view.",
          event: 'new_scheduled_transfer',
          meta: { 'id' => transfer.id, grouping: 'transfers' }
        ).and_return pn
        subject.process
      end

      it 'sends a push notification with expected args for a semi_yearly' do
        rt.update(frequency: 'semi_yearly')
        transfer.update(from: cp, to: account)
        pn =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: '', meta: {}
          )
        expect(pn).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: partner,
          title: "#{partner.first_name} setup a deposit",
          body:
            "#{
              partner.first_name
            } setup a semi yearly $123.45 deposit from Yeah Boi. Tap to view.",
          event: 'new_scheduled_transfer',
          meta: { 'id' => transfer.id, grouping: 'transfers' }
        ).and_return pn
        subject.process
      end
    end
  end
end
