require 'rails_helper'

RSpec.describe Transfers::Responders::Returned do
  let(:account) { create(:account) }
  let(:user) { account.users.first }
  let(:counterparty) do
    create(:counterparty, creator: user, name: 'Bank of Kev')
  end
  let!(:transfer) do
    create(
      :transfer,
      creator: user,
      from: counterparty,
      to: account,
      amount_in_cents: 50_000,
      tp_id: 'ach_123',
      status: 'returned'
    )
  end

  let(:subject) { described_class.new(xfer: transfer) }

  describe '#new' do
    it 'requires the transfer' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#process' do
    context 'for normal ach' do
      it 'generates the correct activity event for the transfer creator' do
        expect(
          user.activity_events.find_by(
            event: Activity::Transfers::Returned::EVENT
          )
        ).to be_nil
        subject.process
        evt =
          user.activity_events.find_by(
            event: Activity::Transfers::Returned::EVENT
          )
        expect(evt.meta).to eq({ id: transfer.id }.stringify_keys)
      end
    end

    context 'for paysomeone' do
      before { transfer.update(context: PaySomeone::Query::CONTEXT) }

      it 'generates the correct activity event for the transfer creator' do
        expect(
          user.activity_events.find_by(
            event: Activity::PaySomeone::Returned::EVENT
          )
        ).to be_nil
        subject.process
        evt =
          user.activity_events.reload.find_by(
            event: Activity::PaySomeone::Returned::EVENT
          )
        expect(evt.meta).to eq(
          { id: transfer.id, source_type: 'transfer' }.stringify_keys
        )
      end
    end
  end
end
