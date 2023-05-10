require 'rails_helper'

RSpec.describe Paychecks::Creator do
  let(:account) { create(:account, :with_limits) }
  let(:user) { account.users.first }
  let(:stream) do
    create(:recurring_item_stream, source: account, flow: 'paycheck')
  end

  subject { described_class.new(data: data, creator: user) }

  describe 'process' do
    let(:data) do
      {
        name: 'My Paycheck',
        amount_in_cents: 1000_00,
        frequency: 'semi_monthly',
        starts_on: Date.today,
        owner_id: user.id,
        day_one: 1,
        day_two: 15,
        account_id: account.id,
        recurring_stream_id: stream.id
      }
    end

    context 'for valid params' do
      it 'creates a paycheck' do
        expect { subject.process }.to change(Paycheck, :count).by(1)
        expect(subject.paycheck).to have_attributes(
          data.except(:recurring_stream_id)
        )
        expect(subject.paycheck.recurring_item_stream).to eq(stream)
      end
    end

    context 'with no recurring stream provided' do
      let(:data) do
        {
          name: 'My Paycheck',
          amount_in_cents: 1000_00,
          frequency: 'semi_monthly',
          starts_on: Date.today,
          owner_id: user.id,
          day_one: 1,
          day_two: 15,
          account_id: account.id
        }
      end
      it 'creates a paycheck with a new stream' do
        expect { subject.process }.to change(RecurringItemStream, :count).by(1)
        expect(subject.paycheck.recurring_item_stream).to be_present
      end
    end
  end
end
