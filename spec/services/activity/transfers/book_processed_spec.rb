require 'rails_helper'

RSpec.describe Activity::Transfers::BookProcessed do
  let(:account) { create(:account, team: create(:team)) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }

  let(:goal) do
    create(
      :goal,
      creator: user,
      user_ids: account.user_ids,
      nickname: 'My Goal'
    )
  end
  let(:transfer) do
    create(
      :transfer,
      from: account,
      to: goal,
      amount_in_cents: 12_345,
      creator: user
    )
  end

  let(:event) do
    ActivityEvent.new(
      user: partner,
      event: 'book_transfer_processed',
      meta: {
        id: transfer.id
      }
    )
  end

  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    it 'returns false if the user is the transfer creator' do
      transfer.update(creator: event.user)
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(event.process).to eq false
    end

    it 'returns false if the transfer isnt a book' do
      transfer.update(
        from: create(:counterparty, creator: user),
        provider: 'ach'
      )
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(event.process).to eq false
    end

    it 'returns false if the user doesnt have new charge notifs turned on' do
      partner.update(push_partner_alerts: false)
      expect(PushNotifications::Creator).to_not receive(:new)
      expect(event.process).to eq false
    end

    context 'when the user wants to receive new charges' do
      before { partner.update(push_partner_alerts: true) }

      context 'book transfer to goal' do
        it 'sends a push notification with expected args' do
          pn =
            PushNotifications::Creator.new(
              user: partner,
              title: '',
              body: '',
              event: '',
              meta: {}
            )
          expect(pn).to receive(:create)
          expect(PushNotifications::Creator).to receive(:new).with(
            user: partner,
            title: 'New transfer to My Goal',
            body: "From Available to Spend \n$123.45",
            event: 'book_transfer_processed',
            no_rollup: true,
            meta: {
              id: goal.id,
              team_id: account.team.id,
              grouping: 'goals'
            }
          ).and_return pn
          subject.process
        end
      end

      context 'book transfer from goal' do
        let(:transfer) do
          create(
            :transfer,
            from: goal,
            to: account,
            amount_in_cents: 12_345,
            creator: user
          )
        end
        it 'sends a push notification with expected args' do
          pn =
            PushNotifications::Creator.new(
              user: partner,
              title: '',
              body: '',
              event: '',
              meta: {}
            )
          expect(pn).to receive(:create)
          expect(PushNotifications::Creator).to receive(:new).with(
            user: partner,
            title: 'New transfer to Available to Spend',
            body: "From My Goal \n$123.45",
            event: 'book_transfer_processed',
            no_rollup: true,
            meta: {
              id: goal.id,
              team_id: account.team.id,
              grouping: 'goals'
            }
          ).and_return pn
          subject.process
        end
      end
    end
  end
end
