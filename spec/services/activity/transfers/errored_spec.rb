require 'rails_helper'

RSpec.describe Activity::Transfers::Errored do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:partner) { account.users.last }
  let!(:relationship) do
    Relationship.create_couple(user: user, partner: partner)
  end

  let(:counterparty) { create(:counterparty, creator: user) }

  let(:transfer) do
    create(
      :transfer,
      from: counterparty,
      to: account,
      amount_in_cents: 12_345,
      creator: user,
      process_at: Time.now.utc
    )
  end

  let(:user_event) do
    ActivityEvent.new(
      user: user, event: 'transfer_errored', meta: { id: transfer.id }
    )
  end
  let(:partner_event) do
    ActivityEvent.new(
      user: partner, event: 'transfer_errored', meta: { id: transfer.id }
    )
  end

  let(:user_subject) { described_class.new(activity_event: user_event) }
  let(:partner_subject) { described_class.new(activity_event: partner_event) }

  describe '#process' do
    context 'for the transfer creator' do
      it 'sends a push notification with expected args' do
        pn =
          PushNotifications::Creator.new(
            user: user, title: '', body: '', event: '', meta: {}
          )
        expect(pn).to receive(:create)
        expect(PushNotifications::Creator).to receive(:new).with(
          user: user,
          title: user_subject.title,
          body: user_subject.push_body,
          event: 'transfer_errored',
          meta: {
            'id' => transfer.id,
            grouping: 'transfers',
            alert_id: a_kind_of(Integer)
          }
        ).and_return pn
        user_subject.process
      end

      it 'creates an alert with expected args' do
        expect { user_subject.process }.to change(Alert, :count).by(1)
        alt = user.alerts.last
        expect(alt.title).to eq user_subject.title
        expect(alt.subtitle).to eq user_subject.alert_body
        expect(alt.event).to eq 'transfer_errored'
        expect(alt.meta).to eq(
          { 'id' => transfer.id, 'grouping' => 'transfers' }
        )
      end
    end
  end

  describe '#title' do
    context 'for the transfer creator' do
      it 'returns the correct title' do
        expect(user_subject.title).to eq 'Your transfer was canceled'
      end
    end

    context 'for the transfer creator partner' do
      it 'returns the correct title if the name ends in s' do
        user.pfm_user.update(first_name: 'Dens')
        expect(partner_subject.title).to eq "Dens' transfer was canceled"
      end

      it 'returns the correct title if the name doesnt end in s' do
        user.pfm_user.update(first_name: 'Dan')
        expect(partner_subject.title).to eq "Dan's transfer was canceled"
      end
    end
  end

  describe '#alert_body' do
    context 'for a non recurring transfer' do
      context 'for the transfer creator' do
        it 'returns the correct copy' do
          expect(
            user_subject.alert_body
          ).to eq 'Your transfer for $123.45 was not completed. Tap for more information.'
        end
      end

      context 'for the transfer creator partner' do
        it 'returns the correct copy if the name ends in s' do
          user.pfm_user.update(first_name: 'Dens')
          expect(
            partner_subject.alert_body
          ).to eq "Dens' transfer for $123.45 was not completed. Tap for more information."
        end

        it 'returns the correct copy if the name doesnt end in s' do
          user.pfm_user.update(first_name: 'Dan')
          expect(
            partner_subject.alert_body
          ).to eq "Dan's transfer for $123.45 was not completed. Tap for more information."
        end
      end
    end

    context 'for a recurring transfer' do
      let(:recurring) do
        build(
          :recurring_transfer,
          creator: user,
          amount_in_cents: 12_345,
          from: counterparty,
          to: account,
          frequency: 'semi_monthly'
        )
      end

      before do
        expect(recurring).to receive(:create_next_transfer).and_return true
        recurring.save
        transfer.update(recurring_transfer_id: recurring.id)
      end

      context 'for the transfer creator' do
        it 'returns the correct copy' do
          expect(
            user_subject.alert_body
          ).to eq 'Your semi monthly transfer for $123.45 was not completed. Tap for more information.'
        end
      end

      context 'for the transfer creator partner' do
        it 'returns the correct copy if the name ends in s' do
          user.pfm_user.update(first_name: 'Dens')
          expect(
            partner_subject.alert_body
          ).to eq "Dens' semi monthly transfer for $123.45 was not completed. Tap for more information."
        end

        it 'returns the correct copy if the name doesnt end in s' do
          user.pfm_user.update(first_name: 'Dan')
          expect(
            partner_subject.alert_body
          ).to eq "Dan's semi monthly transfer for $123.45 was not completed. Tap for more information."
        end
      end
    end
  end

  describe '#push_body' do
    context 'for a non recurring transfer' do
      context 'for the transfer creator' do
        it 'returns the correct copy' do
          expect(
            user_subject.push_body
          ).to eq "There aren't enough funds to complete your $123.45 transfer. Tap here to add funds."
        end
      end

      context 'for the transfer creator partner' do
        it 'returns the correct copy if the name ends in s' do
          user.pfm_user.update(first_name: 'Dens')
          expect(
            partner_subject.push_body
          ).to eq "There aren't enough funds to complete Dens' $123.45 transfer. Tap here to add funds."
        end

        it 'returns the correct copy if the name doesnt end in s' do
          user.pfm_user.update(first_name: 'Dan')
          expect(
            partner_subject.push_body
          ).to eq "There aren't enough funds to complete Dan's $123.45 transfer. Tap here to add funds."
        end
      end
    end

    context 'for a recurring transfer' do
      let(:recurring) do
        build(
          :recurring_transfer,
          creator: user,
          amount_in_cents: 12_345,
          from: counterparty,
          to: account,
          frequency: 'semi_monthly'
        )
      end

      before do
        expect(recurring).to receive(:create_next_transfer).and_return true
        recurring.save
        transfer.update(recurring_transfer_id: recurring.id)
      end

      context 'for the transfer creator' do
        it 'returns the correct copy' do
          expect(
            user_subject.push_body
          ).to eq "There aren't enough funds to complete your semi monthly $123.45 transfer. Tap here to add funds."
        end
      end

      context 'for the transfer creator partner' do
        it 'returns the correct copy if the name ends in s' do
          user.pfm_user.update(first_name: 'Dens')
          expect(
            partner_subject.push_body
          ).to eq "There aren't enough funds to complete Dens' semi monthly $123.45 transfer. Tap here to add funds."
        end

        it 'returns the correct copy if the name doesnt end in s' do
          user.pfm_user.update(first_name: 'Dan')
          expect(
            partner_subject.push_body
          ).to eq "There aren't enough funds to complete Dan's semi monthly $123.45 transfer. Tap here to add funds."
        end
      end
    end
  end
end
