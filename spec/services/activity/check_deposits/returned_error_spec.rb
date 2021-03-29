require 'rails_helper'

RSpec.describe Activity::CheckDeposits::ReturnedError do
  let(:account) { create(:account) }
  let!(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:rel) { Relationship.create_couple(user: user, partner: partner) }
  let(:check_deposit) do
    create(
      :check_deposit,
      to: account,
      creator: user,
      amount_in_cents: 1234,
      memo: 'hi',
      submitted_at: Time.now.utc,
      tp_error: 'Unable to read MICR',
      tp_status: 'returned'
    )
  end
  let(:event) do
    ActivityEvent.new(
      user: user,
      event: 'check_deposit_returned',
      meta: { id: check_deposit.id }
    )
  end
  let(:subject) { described_class.new(activity_event: event) }

  describe '#process' do
    context 'for the deposit owner' do
      it 'creates an alert for the user' do
        expect { subject.process }.to change(Alert, :count).by(1)
        alert = user.reload.alerts.last
        expect(alert.title).to eq 'Your check was returned'
        expect(alert.event).to eq Activity::CheckDeposits::ReturnedError::EVENT
        expect(
          alert.subtitle
        ).to eq 'The check you deposited was returned by the issuing bank. Tap for more details.'
        expect(alert.meta).to eq (
             { 'id' => check_deposit.id, 'grouping' => 'check_deposit' }
           )
        expect(alert.expires_at).to_not eq nil
      end

      it 'sends a push notification to the user' do
        pn =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: 'check_deposit_returned'
          )
        expect(pn).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: user,
          title: 'Your check was returned',
          body:
            'Your $12.34 check was returned by the issuing bank. Tap for more details.',
          event: 'check_deposit_returned',
          meta: {
            'id' => check_deposit.id,
            grouping: 'check_deposit',
            alert_id: a_kind_of(Integer)
          },
          no_rollup: true
        ).and_return pn
        subject.process
      end
    end

    context 'for the partner' do
      let(:event) do
        ActivityEvent.new(
          user: partner,
          event: 'check_deposit_returned',
          meta: { id: check_deposit.id }
        )
      end

      it 'creates an alert for the partner' do
        expect { subject.process }.to change(Alert, :count).by(1)
        alert = partner.reload.alerts.last
        name =
          if user.first_name.last == 's'
            "#{user.first_name}'"
          else
            "#{user.first_name}'s"
          end
        expect(alert.user).to eq partner
        expect(alert.title).to eq "#{name} check was returned"
        expect(alert.event).to eq Activity::CheckDeposits::ReturnedError::EVENT
        expect(alert.subtitle).to eq "The check #{
             user.first_name
           } deposited was returned by the issuing bank. Tap here to message #{
             user.first_name
           }."
        expect(alert.meta).to eq (
             { 'id' => check_deposit.id, 'grouping' => 'messages' }
           )
        expect(alert.expires_at).to_not eq nil
      end

      it 'sends a push notification to the partner' do
        name =
          if user.first_name.last == 's'
            "#{user.first_name}'"
          else
            "#{user.first_name}'s"
          end
        pn =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: 'check_deposit_returned'
          )
        expect(pn).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: partner,
          title: "#{name} check was returned",
          body:
            "#{name} $12.34 check was returned. Tap here to message #{
              user.first_name
            }.",
          event: 'check_deposit_returned',
          meta: {
            'id' => check_deposit.id,
            grouping: 'messages',
            alert_id: a_kind_of(Integer)
          },
          no_rollup: true
        ).and_return pn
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
