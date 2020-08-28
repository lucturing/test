require 'rails_helper'

RSpec.describe Activity::Transfers::Scheduled do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }

  let(:goal) do
    create(
      :goal,
      creator: user, user_ids: account.user_ids, nickname: 'My Goal'
    )
  end
  let(:counterparty) { create(:counterparty, creator: user) }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:transfer) do
    create(
      :transfer,
      from: account, to: goal, amount_in_cents: 12_345, creator: partner
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: user, event: 'new_scheduled_transfer', meta: { id: transfer.id }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'when the user wants to receive new charges' do
      before { user.update(push_new_charges: true) }
      context 'book transfer to goal' do
        it 'sends a push notification with expected args' do
          pn =
            PushNotifications::Creator.new(
              user: user, title: '', body: '', event: '', meta: {}
            )
          expect(pn).to receive(:create)
          expect(PushNotifications::Creator).to receive(:new).with(
            user: user,
            title: "#{partner.first_name} transferred $123.45 to My Goal",
            body: 'Tap to view',
            event: 'new_scheduled_transfer',
            meta: { 'id' => transfer.id, grouping: 'transfers' }
          ).and_return pn
          subject.process
        end
      end

      context 'book transfer to an account' do
        let(:transfer) do
          create(
            :transfer,
            from: goal, to: account, amount_in_cents: 12_345, creator: partner
          )
        end

        it 'sends a push notification with expected args' do
          pn =
            PushNotifications::Creator.new(
              user: user, title: '', body: '', event: '', meta: {}
            )
          expect(pn).to receive(:create)
          expect(PushNotifications::Creator).to receive(:new).with(
            user: user,
            title:
              "#{partner.first_name} transferred $123.45 to available to spend",
            body: 'Tap to view',
            event: 'new_scheduled_transfer',
            meta: { 'id' => transfer.id, grouping: 'transfers' }
          ).and_return pn
          subject.process
        end
      end

      context 'transfer to an account' do
        let(:transfer) do
          create(
            :transfer,
            from: counterparty,
            to: account,
            amount_in_cents: 12_345,
            creator: partner
          )
        end
        it 'sends a push notification with expected args' do
          pn =
            PushNotifications::Creator.new(
              user: user, title: '', body: '', event: '', meta: {}
            )
          expect(pn).to receive(:create)
          expect(PushNotifications::Creator).to receive(:new).with(
            user: user,
            title: "#{partner.first_name} setup a transfer.",
            body: 'Tap to view',
            event: 'new_scheduled_transfer',
            meta: { 'id' => transfer.id, grouping: 'transfers' }
          ).and_return pn
          subject.process
        end

        context 'transfer to a counterparty' do
          let(:transfer) do
            create(
              :transfer,
              from: account,
              to: counterparty,
              amount_in_cents: 12_345,
              creator: partner
            )
          end
          it 'sends a push notification with expected args' do
            pn =
              PushNotifications::Creator.new(
                user: user, title: '', body: '', event: '', meta: {}
              )
            expect(pn).to receive(:create)
            expect(PushNotifications::Creator).to receive(:new).with(
              user: user,
              title: "#{partner.first_name} setup a transfer.",
              body: 'Tap to view',
              event: 'new_scheduled_transfer',
              meta: { 'id' => transfer.id, grouping: 'transfers' }
            ).and_return pn
            subject.process
          end
        end
      end
    end
  end
end
